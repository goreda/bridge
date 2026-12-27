// WebKit: imported by the gor app target.
//
// Declared to the depth Sources/gor/Media/Torrent.swift uses and no further. Every member below is
// established by a call site in that file (the torrent reader's web-view region), not by a wish list: a stub that
// grows past its call sites stops measuring the product and starts describing a framework nobody runs.
@_exported import Foundation
@_exported import AppKit

open class WKWebView: NSView {
    public init(frame: NSRect, configuration: WKWebViewConfiguration) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var navigationDelegate: (any WKNavigationDelegate)?
    @discardableResult
    open func load(_ request: URLRequest) -> WKNavigation? { nil }
    open func stopLoading() {}
    open func evaluateJavaScript(_ script: String, completionHandler: ((Any?, (any Error)?) -> Void)? = nil) {}
}

open class WKWebViewConfiguration: NSObject {
    public override init() { super.init() }
    open var websiteDataStore: WKWebsiteDataStore = WKWebsiteDataStore()
}

open class WKWebsiteDataStore: NSObject {
    public override init() { super.init() }
    open class func `default`() -> WKWebsiteDataStore { WKWebsiteDataStore() }
}

open class WKNavigation: NSObject {}

public protocol WKNavigationDelegate: AnyObject {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!)
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error)
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error)
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView)
}

public extension WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {}
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {}
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {}
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {}
}
