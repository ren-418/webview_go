# webview_go

[![GoDoc](https://godoc.org/github.com/webview/webview_go?status.svg)](https://godoc.org/github.com/webview/webview_go)
[![Go Report Card](https://goreportcard.com/badge/github.com/webview/webview_go)](https://goreportcard.com/report/github.com/webview/webview_go)

Go language binding for the [webview library][webview].

> [!NOTE]
> Versions <= 0.1.1 are available in the [old repository][webview].

## Platform Support

Platform | Technologies
-------- | ------------
Linux    | [GTK][gtk], [WebKitGTK][webkitgtk]
macOS    | Cocoa, [WebKit][webkit]
Windows  | [Windows API][win32-api], [WebView2][ms-webview2]

## Prerequisites

### Linux and BSD

The [GTK][gtk] and [WebKitGTK][webkitgtk] libraries are required for development and distribution.

#### Packages

* Debian/Ubuntu:
  * WebKitGTK 4.1, GTK 3 (recommended):
    * Development: `apt install libgtk-3-dev libwebkit2gtk-4.1-dev`
    * Production: `apt install libgtk-3-0 libwebkit2gtk-4.1-0`
  * WebKitGTK 4.0, GTK 3:
    * Development: `apt install libgtk-3-dev libwebkit2gtk-4.0-dev`
    * Production: `apt install libgtk-3-0 libwebkit2gtk-4.0-37`
* Fedora:
  * WebKitGTK 4.1, GTK 3 (recommended):
    * Development: `dnf install gtk3-devel webkit2gtk4.1-devel`
    * Production: `dnf install gtk3 webkit2gtk4.1`
  * WebKitGTK 4.0, GTK 3:
    * Development: `dnf install gtk3-devel webkit2gtk4.0-devel`
    * Production: `dnf install gtk3 webkit2gtk4.0`

### macOS

* Link frameworks: `WebKit`
* Link libraries: `dl`

### Windows

* [WebView2 from NuGet](https://www.nuget.org/packages/Microsoft.Web.WebView2).
* Windows libraries: `advapi32 ole32 shell32 shlwapi user32 version`

## Getting Started

See [Go package documentation][go-docs] for the Go API documentation, or simply read the source code.

Start with creating a new directory structure for your project.

```sh
mkdir my-project && cd my-project
```

Create a new Go module.

```sh
go mod init example.com/app
```

Save one of the example programs into your project directory.

```sh
curl -sSLo main.go "https://raw.githubusercontent.com/webview/webview_go/master/examples/basic/main.go"
```

Install dependencies.

```sh
go get github.com/webview/webview_go
```

Build the example. On Windows, add `-ldflags="-H windowsgui"` to the command line.

```sh
go build
```

## Linux Build Script

For Linux users, a convenient build script is provided to test the User-Agent functionality:

```sh
# Make the script executable (run once)
chmod +x build.sh

# Build and test
./build.sh

# Or build and run immediately
./build.sh --run
```

The build script will:
- Check for required dependencies (Go, GTK3, WebKit2GTK 4.0 or 4.1)
- Automatically detect and use the available WebKit2GTK version
- Build the User-Agent test example
- Provide instructions for testing the functionality

## User-Agent Support

The library now supports setting custom User-Agent strings on Linux using GTK3 + WebKit2GTK:

```go
package main

import webview "github.com/webview/webview_go"

func main() {
    w := webview.New(false)
    defer w.Destroy()
    
    // Set custom User-Agent
    w.SetUserAgent("MyCustomWebView/1.0 (Linux; Custom Browser)")
    
    w.SetTitle("User-Agent Test")
    w.SetSize(800, 600, webview.HintNone)
    w.Navigate("https://www.whatismybrowser.com/detect/what-is-my-user-agent/")
    w.Run()
}
```

### Platform Support for User-Agent

Platform | Status
-------- | ------
Linux    | ✅ Fully implemented (GTK3 + WebKit2GTK)
macOS    | 🔄 Stub implemented (ready for WKWebView integration)
Windows  | 🔄 Stub implemented (ready for WebView2 integration)

## Notes

Calling `Eval()` or `Dispatch()` before `Run()` does not work because the webview instance has only been configured and not yet started.

## 🚀 Standalone Build (User-Agent Feature)

For a completely clean build that includes the User-Agent feature and avoids all conflicts:

### Quick Start

```bash
# Make the build script executable
chmod +x build_standalone.sh

# Build and run the User-Agent test
./build_standalone.sh --run

# Or just build
./build_standalone.sh
```

### What It Does

The standalone build script will:
- ✅ Check all dependencies (Go, GTK3, WebKit2GTK)
- ✅ Build the webview C++ library from source with User-Agent support
- ✅ Handle WebKit2GTK 4.0/4.1 compatibility automatically
- ✅ Create a completely standalone Go application
- ✅ Build with proper linking to avoid multiple definition errors
- ✅ Set execute permissions on the binary
- ✅ Provide detailed run instructions

### Running the Application

```bash
# Run the standalone application
./run_standalone.sh

# Or run directly
LD_LIBRARY_PATH=../webview/build/core ./user_agent_test
```

The application will:
- Open a window titled "User-Agent Test Example"
- Set custom User-Agent: "MyCustomWebView/1.0 (Linux; Custom Browser)"
- Navigate to https://www.whatismybrowser.com/detect/what-is-my-user-agent/
- Display the custom User-Agent in the webpage

[go-docs]: https://pkg.go.dev/github.com/webview/webview_go
[webview]: https://github.com/webview/webview
[gtk]: https://gtk.org/
[webkit]: https://webkit.org/
[webkitgtk]: https://webkitgtk.org/
[win32-api]: https://docs.microsoft.com/en-us/windows/win32/apiindex/windows-api-list
[ms-webview2]: https://developer.microsoft.com/en-us/microsoft-edge/webview2/
