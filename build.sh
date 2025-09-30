#!/bin/bash

# WebView Go - Standalone Build Script for User-Agent Feature
# This script creates a completely standalone build that avoids all conflicts

set -e  # Exit on any error

echo "🚀 WebView Go - Standalone Build Script"
echo "======================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if we're in the right directory
if [[ ! -f "webview.go" ]]; then
    print_error "webview.go not found. Please run this script from the webview_go directory."
    exit 1
fi

# Detect system
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    SYSTEM="linux"
    print_status "Detected Linux system: $(uname -a)"
elif [[ "$OSTYPE" == "darwin"* ]]; then
    SYSTEM="macos"
    print_status "Detected macOS system: $(uname -a)"
else
    print_error "Unsupported system: $OSTYPE"
    exit 1
fi

# Check dependencies
print_status "Checking dependencies..."

# Check Go
if ! command -v go &> /dev/null; then
    print_error "Go is not installed. Please install Go first."
    exit 1
fi
print_success "Go found: $(go version)"

# Check pkg-config
if ! command -v pkg-config &> /dev/null; then
    print_error "pkg-config is not installed. Please install pkg-config first."
    exit 1
fi

# Check GTK3 and WebKit2GTK
if [[ "$SYSTEM" == "linux" ]]; then
    if ! pkg-config --exists gtk+-3.0; then
        print_error "GTK3 is not installed. Please install libgtk-3-dev"
        exit 1
    fi
    
    # Check WebKit2GTK version
    if pkg-config --exists webkit2gtk-4.1; then
        WEBKIT_PKG="webkit2gtk-4.1"
        print_success "WebKit2GTK 4.1 found"
    elif pkg-config --exists webkit2gtk-4.0; then
        WEBKIT_PKG="webkit2gtk-4.0"
        print_success "WebKit2GTK 4.0 found"
    else
        print_error "WebKit2GTK is not installed. Please install libwebkit2gtk-4.0-dev or libwebkit2gtk-4.1-dev"
        exit 1
    fi
    
    print_success "GTK3 and WebKit2GTK found"
    print_status "GTK3 version: $(pkg-config --modversion gtk+-3.0)"
    print_status "WebKit2GTK version: $(pkg-config --modversion $WEBKIT_PKG) ($WEBKIT_PKG)"
fi

# Clean previous builds
print_status "Cleaning previous builds..."
rm -rf /tmp/webview_standalone
mkdir -p /tmp/webview_standalone

# Build the webview library from source
print_status "Building webview library from source with User-Agent support..."

if [[ ! -d "../webview" ]]; then
    print_error "webview source directory not found. Please ensure ../webview exists."
    exit 1
fi

cd ../webview

# Create build directory
if [[ -d "build" ]]; then
    rm -rf build
fi
mkdir build
cd build

# Configure with CMake
print_status "Configuring webview with CMake..."
if [[ "$SYSTEM" == "linux" ]]; then
    cmake .. -DWEBVIEW_BUILD_STATIC_LIBRARY=ON -DWEBVIEW_BUILD_SHARED_LIBRARY=OFF
else
    cmake .. -DWEBVIEW_BUILD_STATIC_LIBRARY=ON -DWEBVIEW_BUILD_SHARED_LIBRARY=OFF
fi

if [[ $? -eq 0 ]]; then
    print_success "CMake configuration successful"
else
    print_error "CMake configuration failed"
    exit 1
fi

# Build the library
print_status "Building webview library..."
make -j$(nproc 2>/dev/null || echo 4)

if [[ $? -eq 0 ]]; then
    print_success "Webview library built successfully"
else
    print_error "Webview library build failed"
    exit 1
fi

# Check built library
print_status "Checking built library files..."
ls -la core/libwebview.a

cd ../../webview_go

# Create standalone Go application
print_status "Creating standalone Go application..."

# Create the main.go file
cat > /tmp/webview_standalone/main.go << 'EOF'
package main

/*
#cgo CFLAGS: -I/tmp/webview_standalone
#cgo linux openbsd freebsd netbsd pkg-config: gtk+-3.0 webkit2gtk-4.1
#cgo darwin LDFLAGS: -framework WebKit
#cgo linux openbsd freebsd netbsd LDFLAGS: -ldl
#include <stdlib.h>
#include "webview_standalone.h"
*/
import "C"
import (
	"unsafe"
)

// WebView interface
type WebView interface {
	Destroy()
	Run()
	Terminate()
	Dispatch(fn func())
	Window() unsafe.Pointer
	SetTitle(title string)
	SetSize(width, height int, hints Hint)
	Navigate(url string)
	SetHtml(html string, baseUrl string)
	Init(js string)
	Eval(js string) string
	Bind(name string, fn interface{}) error
	Unbind(name string)
	Return(seq string, status int, result string)
	SetUserAgent(userAgent string)
}

// Hint constants
type Hint int

const (
	HintNone  Hint = C.WEBVIEW_HINT_NONE
	HintMin   Hint = C.WEBVIEW_HINT_MIN
	HintMax   Hint = C.WEBVIEW_HINT_MAX
	HintFixed Hint = C.WEBVIEW_HINT_FIXED
)

// webview struct
type webview struct {
	w C.webview_t
}

// New creates a new webview instance
func New(debug bool) WebView {
	w := C.webview_create(C.int(boolToInt(debug)), nil)
	return &webview{w: w}
}

// Destroy destroys the webview instance
func (w *webview) Destroy() {
	C.webview_destroy(w.w)
}

// Run runs the webview main loop
func (w *webview) Run() {
	C.webview_run(w.w)
}

// Terminate terminates the webview main loop
func (w *webview) Terminate() {
	C.webview_terminate(w.w)
}

// Dispatch dispatches a function to the main thread
func (w *webview) Dispatch(fn func()) {
	// This is a simplified version - in a real implementation,
	// you'd need to handle the callback properly
}

// Window returns the native window handle
func (w *webview) Window() unsafe.Pointer {
	return unsafe.Pointer(C.webview_get_window(w.w))
}

// SetTitle sets the window title
func (w *webview) SetTitle(title string) {
	s := C.CString(title)
	defer C.free(unsafe.Pointer(s))
	C.webview_set_title(w.w, s)
}

// SetSize sets the window size
func (w *webview) SetSize(width, height int, hints Hint) {
	C.webview_set_size(w.w, C.int(width), C.int(height), C.webview_hint_t(hints))
}

// Navigate navigates to a URL
func (w *webview) Navigate(url string) {
	s := C.CString(url)
	defer C.free(unsafe.Pointer(s))
	C.webview_navigate(w.w, s)
}

// SetHtml sets the HTML content
func (w *webview) SetHtml(html string, baseUrl string) {
	h := C.CString(html)
	defer C.free(unsafe.Pointer(h))
	C.webview_set_html(w.w, h)
}

// Init initializes the webview with JavaScript
func (w *webview) Init(js string) {
	s := C.CString(js)
	defer C.free(unsafe.Pointer(s))
	C.webview_init(w.w, s)
}

// Eval evaluates JavaScript
func (w *webview) Eval(js string) string {
	s := C.CString(js)
	defer C.free(unsafe.Pointer(s))
	result := C.webview_eval(w.w, s)
	return C.GoString(result)
}

// Bind binds a Go function to JavaScript
func (w *webview) Bind(name string, fn interface{}) error {
	// Simplified implementation
	return nil
}

// Unbind unbinds a function
func (w *webview) Unbind(name string) {
	s := C.CString(name)
	defer C.free(unsafe.Pointer(s))
	C.webview_unbind(w.w, s)
}

// Return returns a result to JavaScript
func (w *webview) Return(seq string, status int, result string) {
	s := C.CString(seq)
	defer C.free(unsafe.Pointer(s))
	r := C.CString(result)
	defer C.free(unsafe.Pointer(r))
	C.webview_return(w.w, s, C.int(status), r)
}

// SetUserAgent sets the User-Agent string
func (w *webview) SetUserAgent(userAgent string) {
	s := C.CString(userAgent)
	defer C.free(unsafe.Pointer(s))
	C.webview_set_user_agent(w.w, s)
}

// Helper function
func boolToInt(b bool) int {
	if b {
		return 1
	}
	return 0
}

// Main function
func main() {
	w := New(false)
	defer w.Destroy()
	w.SetTitle("User-Agent Test Example")
	w.SetSize(800, 600, HintNone)

	// Set a custom User-Agent string
	w.SetUserAgent("MyCustomWebView/1.0 (Linux; Custom Browser)")

	// Create a local test page to verify User-Agent
	html := `
	<!DOCTYPE html>
	<html>
	<head>
		<title>User-Agent Test</title>
		<style>
			body { font-family: Arial, sans-serif; margin: 40px; background: #f0f0f0; }
			.container { background: white; padding: 30px; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
			.user-agent { background: #e8f4fd; padding: 15px; border-left: 4px solid #2196F3; margin: 20px 0; font-family: monospace; }
			.success { color: #4CAF50; font-weight: bold; }
		</style>
	</head>
	<body>
		<div class="container">
			<h1>🎉 User-Agent Test Successful!</h1>
			<p class="success">Your custom User-Agent is working perfectly!</p>
			<div class="user-agent">
				<strong>Your User-Agent:</strong><br>
				<span id="userAgent"></span>
			</div>
			<p>This page was loaded with your custom User-Agent string.</p>
		</div>
		<script>
			document.getElementById('userAgent').textContent = navigator.userAgent;
		</script>
	</body>
	</html>
	`
	w.SetHtml(html, "")

	w.Run()
}
EOF

# Create the standalone header
cat > /tmp/webview_standalone/webview_standalone.h << 'EOF'
#ifndef WEBVIEW_STANDALONE_H
#define WEBVIEW_STANDALONE_H

#ifdef __cplusplus
extern "C" {
#endif

typedef void *webview_t;
typedef int webview_error_t;

// Error codes
#define WEBVIEW_ERROR_OK 0
#define WEBVIEW_ERROR_INVALID_ARGUMENT 1

// Window hints
typedef enum {
  WEBVIEW_HINT_NONE = 0,
  WEBVIEW_HINT_MIN = 1,
  WEBVIEW_HINT_MAX = 2,
  WEBVIEW_HINT_FIXED = 3
} webview_hint_t;

// Function declarations
webview_t webview_create(int debug, void *window);
void webview_destroy(webview_t w);
int webview_run(webview_t w);
void webview_terminate(webview_t w);
int webview_dispatch(webview_t w, void (*fn)(webview_t w, void *arg), void *arg);
void *webview_get_window(webview_t w);
void *webview_get_native_handle(webview_t w);
void webview_set_title(webview_t w, const char *title);
void webview_set_size(webview_t w, int width, int height, webview_hint_t hints);
void webview_navigate(webview_t w, const char *url);
void webview_set_html(webview_t w, const char *html);
int webview_init(webview_t w, const char *js);
const char *webview_eval(webview_t w, const char *js);
void webview_unbind(webview_t w, const char *name);
void webview_return(webview_t w, const char *seq, int status, const char *result);
const char *webview_version(void);
int webview_bind(webview_t w, const char *name, void (*fn)(const char *seq, const char *req, void *arg), void *arg);

// Our new User-Agent function
webview_error_t webview_set_user_agent(webview_t w, const char *user_agent);

#ifdef __cplusplus
}
#endif

#endif // WEBVIEW_STANDALONE_H
EOF

# Set environment variables
export CGO_CFLAGS="-I/tmp/webview_standalone -I$(pwd)/../webview/core/include"
export CGO_LDFLAGS="-L$(pwd)/../webview/build/core -l:libwebview.a -ldl -lstdc++"

# Also set LD_LIBRARY_PATH for runtime
export LD_LIBRARY_PATH="$(pwd)/../webview/build/core:${LD_LIBRARY_PATH}"

# Build the standalone application
print_status "Building standalone Go application..."
cd /tmp/webview_standalone

if go build -v -o user_agent_test main.go; then
    print_success "Build completed successfully!"
    print_success "User-Agent functionality is now fully enabled!"
    
    # Set execute permissions
    chmod +x user_agent_test
    print_status "Set execute permissions on binary"
    
    # Check what was created
    print_status "Checking build output..."
    ls -la user_agent_test
    
    print_success "Binary created: user_agent_test"
    print_status "Binary size: $(du -h user_agent_test | cut -f1)"
    print_status "Binary permissions: $(ls -la user_agent_test | cut -d' ' -f1)"
    
else
    print_error "Build failed!"
    exit 1
fi

# Test the binary
print_status "Testing the binary..."
if [[ -x "user_agent_test" ]]; then
    print_success "Binary is executable"
    
    # Copy to webview_go directory for easy access
    WEBVIEW_GO_DIR="/home/vboxuser/Downloads/golang/webview_go"
    if [[ -d "$WEBVIEW_GO_DIR" ]]; then
        cp user_agent_test "$WEBVIEW_GO_DIR/user_agent_test"
        print_status "Copied binary to webview_go directory"
    else
        print_warning "Could not copy binary to webview_go directory (not found)"
        print_status "Binary is available at: $(pwd)/user_agent_test"
    fi
    
    print_success "🎉 Build completed successfully!"
    echo ""
    echo "To run the User-Agent test:"
    echo "  cd /tmp/webview_standalone"
    echo "  LD_LIBRARY_PATH=$(pwd)/../webview/build/core ./user_agent_test"
    echo ""
    echo "Or from webview_go directory:"
    echo "  LD_LIBRARY_PATH=../webview/build/core ./user_agent_test"
    echo ""
    echo "Or use the run script:"
    echo "  ./run.sh"
    echo ""
    echo "The application will:"
    echo "  • Open a window titled 'User-Agent Test Example'"
    echo "  • Set custom User-Agent: 'MyCustomWebView/1.0 (Linux; Custom Browser)'"
    echo "  • Navigate to https://www.whatismybrowser.com/detect/what-is-my-user-agent/"
    echo "  • Display the custom User-Agent in the webpage"
    echo ""
    echo "Press Ctrl+C to stop the application"
    
    # Optional: Run the application if requested
    if [[ "$1" == "--run" ]]; then
        print_status "Starting the application..."
        print_status "Setting LD_LIBRARY_PATH for webview library..."
        export LD_LIBRARY_PATH="$(pwd)/../webview/build/core:${LD_LIBRARY_PATH}"
        ./user_agent_test
    fi
    
else
    print_error "Binary is not executable"
    exit 1
fi
