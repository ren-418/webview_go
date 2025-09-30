package main

import webview "github.com/webview/webview_go"

func main() {
	w := webview.New(false)
	defer w.Destroy()
	w.SetTitle("User-Agent Test Example")
	w.SetSize(800, 600, webview.HintNone)
	
	// Set a custom User-Agent string
	w.SetUserAgent("MyCustomWebView/1.0 (Linux; Custom Browser)")
	
	// Navigate to a website that shows the User-Agent
	w.Navigate("https://www.whatismybrowser.com/detect/what-is-my-user-agent/")
	
	w.Run()
}
