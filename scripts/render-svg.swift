// Renders an SVG to a PNG with WebKit on a transparent background, for `make icon`.
// WebKit is used because NSImage's SVG support ignores filters such as the icon's soft shadows.
// The PNG is 1024 pt square, so 2048 px on a Retina display; `make icon` scales it down.
// Usage: swift scripts/render-svg.swift <in.svg> <out.png>
import AppKit
import WebKit

let args = CommandLine.arguments
guard args.count == 3 else {
    fputs("usage: render-svg.swift <in.svg> <out.png>\n", stderr)
    exit(2)
}
let size = 1024.0
let svg = try String(contentsOfFile: args[1], encoding: .utf8)

final class Renderer: NSObject, WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish _: WKNavigation!) {
        // Give WebKit a moment to paint filters before taking the snapshot.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            let config = WKSnapshotConfiguration()
            config.rect = webView.bounds
            webView.takeSnapshot(with: config) { image, error in
                guard let cgImage = image?.cgImage(forProposedRect: nil, context: nil, hints: nil),
                      let png = NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
                else {
                    fputs("render-svg: \(error?.localizedDescription ?? "no image")\n", stderr)
                    exit(1)
                }
                do { try png.write(to: URL(fileURLWithPath: args[2])) } catch {
                    fputs("render-svg: \(error.localizedDescription)\n", stderr)
                    exit(1)
                }
                exit(0)
            }
        }
    }
}

let app = NSApplication.shared
let renderer = Renderer()
let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: size, height: size))
webView.setValue(false, forKey: "drawsBackground")
webView.navigationDelegate = renderer
webView.loadHTMLString(
    "<html><body style='margin:0;background:transparent'><div style='width:1024px;height:1024px'>\(svg)</div></body></html>",
    baseURL: nil)
let window = NSWindow(contentRect: webView.frame, styleMask: [.borderless], backing: .buffered, defer: false)
window.contentView = webView
app.run()
