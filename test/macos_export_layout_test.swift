import Cocoa
import WebKit

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
var finished = false
final class LayoutProbe: NSObject, WKNavigationDelegate {
  let view = WKWebView(frame: NSRect(x: 0, y: 0, width: 1280, height: 900))
  let widths: [CGFloat] = [1280, 794, 658, 420, 1280]
  var index = 0
  func start(_ path: String) {
    view.navigationDelegate = self
    view.loadFileURL(URL(fileURLWithPath: path), allowingReadAccessTo: URL(fileURLWithPath: path).deletingLastPathComponent())
  }
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { poll() }
  func poll() {
    view.evaluateJavaScript("window.markerExport") { value, error in
      if let error = error { self.fail(error.localizedDescription); return }
      if let state = value as? [String: Any] {
        if let error = state["error"] { self.fail("\(error)"); return }
        if state["ready"] as? Bool == true { self.measure(); return }
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self.poll() }
    }
  }
  func measure() {
    let printMode = index == widths.count
    if !printMode { view.setFrameSize(NSSize(width: widths[index], height: 900)) }
    let script = """
    await new Promise(r=>setTimeout(r,50));
    if (printMode) window.markerPreparePrint(); else window.markerFitExport();
    const root=document.getElementById('document'), width=root.clientWidth;
    const formulas=Array.from(root.querySelectorAll('.math-block'));
    const overflow=formulas.some(n=>n.scrollWidth>n.clientWidth+2);
    const wide=Array.from(root.querySelectorAll('table,img,.mermaid svg')).some(n=>n.getBoundingClientRect().width>width+2);
    return {width,overflow,wide,formulas:formulas.length,math:formulas.map(n=>({available:n.clientWidth,scroll:n.scrollWidth,font:n.querySelector('.katex').style.fontSize,natural:n.querySelector('.katex').scrollWidth}))};
    """
    view.callAsyncJavaScript(script, arguments: ["printMode": printMode], in: nil, in: .page) { result in
      switch result {
      case .failure(let error): self.fail(error.localizedDescription)
      case .success(let value):
        guard let state = value as? [String: Any], state["overflow"] as? Bool == false,
              state["wide"] as? Bool == false, state["formulas"] as? Int == 1 else {
          self.fail("Layout clipped: \(value)"); return
        }
        if printMode {
          guard let width = state["width"] as? Double, abs(width - 657.6378) < 1 else { self.fail("Print content width differs"); return }
          print("PASS: formulas, table and Mermaid fit wide/narrow screens and A4 content")
          finished = true
        } else { self.index += 1; self.measure() }
      }
    }
  }
  func fail(_ message: String) { fputs("FAILED: \(message)\n", stderr); exit(1) }
}
let probe = LayoutProbe()
probe.start(CommandLine.arguments[1])
let deadline = Date().addingTimeInterval(90)
while !finished && Date() < deadline { RunLoop.current.run(until: Date().addingTimeInterval(0.05)) }
if !finished { fputs("Layout probe timed out\n", stderr); exit(2) }
