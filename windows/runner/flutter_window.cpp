#include "flutter_window.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <dwmapi.h>
#include <shellapi.h>

#include <optional>
#include <string>
#include <variant>

#include "flutter/generated_plugin_registrant.h"

namespace {

// Keep Windows' resizable frame on three sides. window_manager 0.5.1
// otherwise reserves eight physical pixels at every display scale.
void LayoutClientArea(HWND hwnd, WPARAM wparam, LPARAM lparam) {
  auto& client = reinterpret_cast<NCCALCSIZE_PARAMS*>(lparam)->rgrc[0];
  const RECT outer = client;
  DefWindowProc(hwnd, WM_NCCALCSIZE, wparam, lparam);
  if (!IsZoomed(hwnd)) {
    // DWMWA_VISIBLE_FRAME_BORDER_THICKNESS (Windows 11). Windows 10
    // has no visible top border. Older SDKs do not name this value.
    UINT thickness = 0;
    if (FAILED(DwmGetWindowAttribute(hwnd, 37, &thickness, sizeof(thickness)))) {
      thickness = 0;
    }
    client.top = outer.top + static_cast<LONG>(thickness);
    return;
  }

  // The maximized window extends past the work area by the invisible
  // resize border. Use the destination monitor even on a restore.
  client.top = outer.top + (outer.bottom - client.bottom);
  MONITORINFO monitor{};
  monitor.cbSize = sizeof(monitor);
  if (!GetMonitorInfo(MonitorFromRect(&outer, MONITOR_DEFAULTTONEAREST),
                      &monitor)) {
    return;
  }
  client = monitor.rcWork;
  // Keep an auto-hidden taskbar reachable on any edge of this monitor.
  APPBARDATA bar{};
  bar.cbSize = sizeof(bar);
  for (UINT edge = ABE_LEFT; edge <= ABE_BOTTOM; ++edge) {
    bar.uEdge = edge;
    bar.rc = monitor.rcMonitor;
    if (SHAppBarMessage(ABM_GETAUTOHIDEBAREX, &bar)) {
      switch (edge) {
        case ABE_LEFT: ++client.left; break;
        case ABE_TOP: ++client.top; break;
        case ABE_RIGHT: --client.right; break;
        case ABE_BOTTOM: --client.bottom; break;
      }
    }
  }
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  flutter::MethodChannel<flutter::EncodableValue> appearance(
      flutter_controller_->engine()->messenger(), "cullimingo/appearance",
      &flutter::StandardMethodCodec::GetInstance());
  appearance.SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() == "integrateTitleBar") {
      integrated_title_bar_ = true;
      result->Success();
      return;
    }
    if (call.method_name() != "setTheme" || !call.arguments()) {
      result->NotImplemented();
      return;
    }
    const auto* theme = std::get_if<std::string>(call.arguments());
    if (!theme) {
      result->Error("bad-arguments", "Expected a theme name");
      return;
    }
    SetDarkFrame(*theme == "dark");
    result->Success();
  });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // main.dart shows the window itself (window_manager's waitUntilReadyToShow,
  // after restoring its bounds). The template's Show() here ran on the first
  // frame with SW_SHOWNORMAL — after main.dart had re-maximized the window —
  // and so un-maximized it again on every start.
  flutter_controller_->engine()->SetNextFrameCallback([&]() {});

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // window_manager removes WS_THICKFRAME in full screen. Leave its
  // edge-to-edge layout alone, including on a previously maximized window.
  if (integrated_title_bar_ && message == WM_NCCALCSIZE && wparam &&
      (GetWindowLongPtr(hwnd, GWL_STYLE) & WS_THICKFRAME) != 0) {
    LayoutClientArea(hwnd, wparam, lparam);
    return 0;
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
