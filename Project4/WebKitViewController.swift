//
//  ViewController.swift
//  Project4
//
//  Created by Macedo on 04/02/26.
//

import UIKit
import WebKit

class WebKitViewController: UIViewController, WKNavigationDelegate {
    var webView: WKWebView!
    var progressView: UIProgressView!
    var initialWebsite: String?
    var websites: [String]?
    var previousPageButton: UIBarButtonItem!
    var nextPageButton: UIBarButtonItem!
    
    private var canGoForwardObservation: NSKeyValueObservation?

    override func loadView() {
        view = UIView()
        view.backgroundColor = .systemBackground

        webView = WKWebView()
        webView.navigationDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(webView)
        
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        webView.addObserver(
            self,
            forKeyPath: #keyPath(WKWebView.estimatedProgress),
            options: .new,
            context: nil
        )
        webView.addObserver(
            self,
            forKeyPath: #keyPath(WKWebView.canGoBack),
            options: .new,
            context: nil
        )
        
        canGoForwardObservation = webView.observe(\.canGoForward, options: .new) { [weak self] webView, change in
            print(change.oldValue as Any, "->", change.newValue as Any)
            self?.nextPageButton.isEnabled = webView.canGoForward
        }
        
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Open",
            style: .plain,
            target: self,
            action: #selector(openTapped)
        )
        
        progressView = UIProgressView(progressViewStyle: .default)
        
        previousPageButton = UIBarButtonItem(
            image: UIImage(systemName: "chevron.left"),
            style: .plain,
            target: self,
            action: #selector(goBack)
        )
        previousPageButton.isEnabled = false
        
        nextPageButton = UIBarButtonItem(
            image: UIImage(systemName: "chevron.right"),
            style: .plain,
            target: self,
            action: #selector(goForward)
        )
        nextPageButton.isEnabled = false
        
        let progressButton = UIBarButtonItem(customView: progressView)
        let spacer = UIBarButtonItem(
            barButtonSystemItem: .flexibleSpace,
            target: nil,
            action: nil
        )
        let refresh = UIBarButtonItem(
            barButtonSystemItem: .refresh,
            target: webView,
            action: #selector(webView.reload)
        )
        
        toolbarItems = [previousPageButton, spacer, nextPageButton, spacer, progressButton, spacer, refresh]
        navigationController?.isToolbarHidden = false
        
        let url = URL(string: "https://" + initialWebsite!)!
        webView.load(URLRequest(url: url))
        webView.allowsBackForwardNavigationGestures = true
        
        title = webView.title
    }
    
    deinit {
        webView.removeObserver(self, forKeyPath: "estimatedProgress")
        webView.removeObserver(self, forKeyPath: "canGoBack")
    }
    
    @objc func goBack() {
        webView.goBack()
    }
    
    @objc func goForward() {
        webView.goForward()
    }
    
    override func observeValue(
        forKeyPath keyPath: String?,
        of object: Any?,
        change: [NSKeyValueChangeKey : Any]?,
        context: UnsafeMutableRawPointer?
    ) {
        guard let keyPath = keyPath else { return }

        switch keyPath {
        case "estimatedProgress":
            progressView.progress = Float(webView.estimatedProgress)
        case "canGoBack":
            previousPageButton.isEnabled = webView.canGoBack
        case "canGoForward":
            nextPageButton.isEnabled = webView.canGoForward
        default:
            break
        }
    }

    
    @objc func openTapped() {
        let ac = UIAlertController(
            title: "Open page...",
            message: nil,
            preferredStyle: .actionSheet
        )
        
        for website in websites! {
            ac.addAction(
                UIAlertAction(
                    title: website,
                    style: .default,
                    handler: openPage
                )
            )
        }
        
        ac.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        if let popover = ac.popoverPresentationController {
            popover.barButtonItem = navigationItem.rightBarButtonItem
        }
        
        present(ac, animated: true)
    }
    
    @objc func openPage(action: UIAlertAction) {
        let url = URL(string: "https://" + action.title!)!
        webView.load(URLRequest(url: url))
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        title = webView.title
        nextPageButton.isEnabled = webView.canGoForward
        previousPageButton.isEnabled = webView.canGoBack
    }
    
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        let url = navigationAction.request.url
        guard let host = url?.host() else {
            decisionHandler(.cancel)
            return
        }
        
        
        for website in websites! {
            print("Host: \(host)")
            print("Website: \(website)")
            
            if host == website {
                decisionHandler(.allow)
                return
            }
        }
        
        decisionHandler(.cancel)
        showInvalidUrlAlert(for: host)
    }
    
    func showInvalidUrlAlert(for host: String) {
        let alert = UIAlertController(
            title: "Unexpected URL",
            message: "Are you sure that you want to open this URL?",
            preferredStyle: .alert
        )
        
        alert.addAction(
            UIAlertAction(
                title: "Yes, continue",
                style: .default
            ) { action in
                self.allowUnsecureUrlNavigation(action: action, host: host)
            }
        )
        
        alert.addAction(
            UIAlertAction(
                title: "No, cancel",
                style: .cancel
            )
        )
        
        present(alert, animated: true)
    }
    
    func allowUnsecureUrlNavigation(action: UIAlertAction, host: String) {
        guard let url = URL(string: "https://\(host)") else { return }
        
        websites!.append(host)
        
        webView.load(URLRequest(url: url))
    }
}
