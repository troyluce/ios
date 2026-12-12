import SwiftUI
import UIKit

/// Enumerates builder children on iOS 17, before SwiftUI exposed Group(subviews:).
struct KettuSubviews<Content: View, Result: View>: View {
  let subviews: Content
  @ViewBuilder let transform: (_VariadicView.Children) -> Result

  var body: some View {
    _VariadicView.Tree(Root(transform: transform)) { subviews }
  }

  private struct Root: _VariadicView_MultiViewRoot {
    let transform: (_VariadicView.Children) -> Result
    func body(children: _VariadicView.Children) -> some View { transform(children) }
  }
}

enum KettuScrollPhase: Equatable { case idle, tracking, interacting, decelerating, animating }
enum KettuScrollAnchorRole { case alignment, initialOffset, sizeChanges }

struct KettuScrollGeometry {
  var contentOffset: CGPoint
  var contentSize: CGSize
  var containerSize: CGSize
  var contentInsets: EdgeInsets
  var visibleRect: CGRect { CGRect(origin: contentOffset, size: containerSize) }
}

@Observable @MainActor
final class KettuScrollPosition {
  var native: Any?
  var target: CGPoint?
  weak var scrollView: UIScrollView?

  init(edge: Edge) {
    if #available(iOS 18.0, *) { native = ScrollPosition(edge: edge) }
  }

  func scrollTo(y: CGFloat) {
    if #available(iOS 18.0, *), var value = native as? ScrollPosition {
      value.scrollTo(y: y)
      native = value
    } else {
      scrollTo(point: CGPoint(x: scrollView?.contentOffset.x ?? 0, y: y))
    }
  }

  func scrollTo(point: CGPoint) {
    if #available(iOS 18.0, *), var value = native as? ScrollPosition {
      value.scrollTo(point: point)
      native = value
    } else {
      target = point
      scrollView?.setContentOffset(point, animated: !UIAccessibility.isReduceMotionEnabled)
    }
  }
}

extension View {
  func kettuToolbarVisibility(_ visibility: Visibility, for bar: ToolbarPlacement) -> some View {
    toolbar(visibility, for: bar)
  }

  @ViewBuilder
  func kettuDefaultScrollAnchor(_ anchor: UnitPoint?, role: KettuScrollAnchorRole) -> some View {
    if #available(iOS 18.0, *) {
      switch role {
      case .alignment: defaultScrollAnchor(anchor, for: .alignment)
      case .initialOffset: defaultScrollAnchor(anchor, for: .initialOffset)
      case .sizeChanges: defaultScrollAnchor(anchor, for: .sizeChanges)
      }
    } else if role == .initialOffset {
      defaultScrollAnchor(anchor)
    } else {
      self
    }
  }

  @ViewBuilder
  func kettuFormBare() -> some View {
    if #available(iOS 18.0, *) { containerValue(\.formBare, true) } else { self }
  }

  @ViewBuilder
  func kettuFormFootnote() -> some View {
    if #available(iOS 18.0, *) { containerValue(\.formFootnote, true) } else { self }
  }

  @ViewBuilder
  func kettuFormRowInsets(_ insets: EdgeInsets) -> some View {
    if #available(iOS 18.0, *) { containerValue(\.formRowInsets, insets) } else { listRowInsets(insets) }
  }

  @ViewBuilder
  func kettuFormRowFill(_ color: Color) -> some View {
    if #available(iOS 18.0, *) { containerValue(\.formRowFill, color) } else { listRowBackground(color) }
  }

  @ViewBuilder
  func kettuScrollPosition(_ position: Binding<KettuScrollPosition>) -> some View {
    if #available(iOS 18.0, *) {
      scrollPosition(
        Binding(get: { position.wrappedValue.native as! ScrollPosition }, set: { position.wrappedValue.native = $0 }))
    } else {
      background(ScrollProbe(position: position.wrappedValue))
    }
  }

  @ViewBuilder
  func kettuOnScrollGeometryChange<T: Equatable>(
    for type: T.Type, of transform: @escaping (KettuScrollGeometry) -> T,
    action: @escaping (T, T) -> Void
  ) -> some View {
    if #available(iOS 18.0, *) {
      onScrollGeometryChange(for: type) { value in
        transform(
          KettuScrollGeometry(
            contentOffset: value.contentOffset, contentSize: value.contentSize,
            containerSize: value.containerSize, contentInsets: value.contentInsets))
      } action: {
        action($0, $1)
      }
    } else {
      modifier(LegacyScrollGeometry(transform: transform, action: action))
    }
  }

  @ViewBuilder
  func kettuOnScrollPhaseChange(_ action: @escaping (KettuScrollPhase, KettuScrollPhase) -> Void) -> some View {
    if #available(iOS 18.0, *) {
      onScrollPhaseChange { old, new in
        func phase(_ value: ScrollPhase) -> KettuScrollPhase {
          switch value {
          case .idle: .idle
          case .tracking: .tracking
          case .interacting: .interacting
          case .decelerating: .decelerating
          case .animating: .animating
          @unknown default: .idle
          }
        }
        action(phase(old), phase(new))
      }
    } else {
      background(ScrollProbe(onPhase: action))
    }
  }

  @ViewBuilder
  func kettuOnScrollVisibilityChange(threshold: Double, _ action: @escaping (Bool) -> Void) -> some View {
    if #available(iOS 18.0, *) {
      onScrollVisibilityChange(threshold: threshold, action)
    } else {
      onGeometryChange(for: Bool.self) { proxy in
        let frame = proxy.frame(in: .global)
        let visible = frame.intersection(UIScreen.main.bounds)
        return !visible.isNull && frame.height > 0 && visible.height / frame.height >= threshold
      } action: {
        action($0)
      }
      .onDisappear { action(false) }
    }
  }
}

private struct LegacyScrollGeometry<T: Equatable>: ViewModifier {
  let transform: (KettuScrollGeometry) -> T
  let action: (T, T) -> Void
  @State private var previous: T?

  func body(content: Content) -> some View {
    content.background(
      ScrollProbe(onGeometry: { geometry in
        let next = transform(geometry)
        if let previous, previous != next { action(previous, next) } else if previous == nil { action(next, next) }
        previous = next
      }))
  }
}

/// Observes UIKit's existing scroll view without replacing SwiftUI's delegate.
private struct ScrollProbe: UIViewRepresentable {
  var position: KettuScrollPosition? = nil
  var onGeometry: ((KettuScrollGeometry) -> Void)? = nil
  var onPhase: ((KettuScrollPhase, KettuScrollPhase) -> Void)? = nil

  func makeUIView(context: Context) -> ProbeView { ProbeView() }
  func updateUIView(_ view: ProbeView, context: Context) {
    view.owner = self
    view.connect()
  }

  static func dismantleUIView(_ view: ProbeView, coordinator: ()) { view.disconnect() }

  final class ProbeView: UIView {
    var owner = ScrollProbe()
    weak var scroll: UIScrollView?
    var observations: [NSKeyValueObservation] = []
    var phase = KettuScrollPhase.idle
    var idleWork: DispatchWorkItem?

    override func didMoveToWindow() {
      super.didMoveToWindow()
      if window == nil { disconnect() } else { connect() }
    }

    func disconnect() {
      idleWork?.cancel()
      observations.removeAll()
      scroll?.panGestureRecognizer.removeTarget(self, action: #selector(panChanged))
      scroll = nil
    }

    func connect() {
      DispatchQueue.main.async { [weak self] in
        guard let self, self.window != nil else { return }
        func find(_ view: UIView) -> UIScrollView? {
          if let value = view as? UIScrollView { return value }
          for child in view.subviews { if let value = find(child) { return value } }
          return nil
        }
        var parent = self.superview
        var found: UIScrollView?
        while let node = parent, found == nil {
          found = (node as? UIScrollView) ?? find(node)
          parent = node.superview
        }
        guard let found else { return }
        self.owner.position?.scrollView = found
        guard self.scroll !== found else { return }
        self.disconnect()
        self.scroll = found
        self.observations = [
          found.observe(\.contentOffset, options: [.new]) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.changed() }
          },
          found.observe(\.contentSize, options: [.new]) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.changed() }
          },
          found.observe(\.bounds, options: [.new]) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.changed() }
          },
        ]
        found.panGestureRecognizer.addTarget(self, action: #selector(self.panChanged))
        if let point = self.owner.position?.target { found.setContentOffset(point, animated: false) }
        self.changed()
      }
    }

    func setPhase(_ next: KettuScrollPhase) {
      guard next != phase else { return }
      let old = phase
      phase = next
      owner.onPhase?(old, next)
    }

    @objc func panChanged() {
      guard let scroll else { return }
      switch scroll.panGestureRecognizer.state {
      case .began, .changed: setPhase(.interacting)
      case .ended: setPhase(scroll.isDecelerating ? .decelerating : .idle)
      case .cancelled, .failed: setPhase(.idle)
      default: break
      }
    }

    func changed() {
      guard let scroll else { return }
      let insets = scroll.adjustedContentInset
      let geometry = KettuScrollGeometry(
        contentOffset: scroll.contentOffset, contentSize: scroll.contentSize,
        containerSize: scroll.bounds.size,
        contentInsets: EdgeInsets(top: insets.top, leading: insets.left, bottom: insets.bottom, trailing: insets.right))
      DispatchQueue.main.async { [weak self] in self?.owner.onGeometry?(geometry) }
      if scroll.isDragging { setPhase(.interacting) } else if scroll.isDecelerating { setPhase(.decelerating) }
      idleWork?.cancel()
      let work = DispatchWorkItem { [weak self] in
        guard let self, let scroll = self.scroll, !scroll.isDragging, !scroll.isDecelerating else { return }
        self.setPhase(.idle)
      }
      idleWork = work
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
    }
  }
}
