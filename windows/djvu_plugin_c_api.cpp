#include "include/djvu/djvu_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "djvu_plugin.h"

void DjvuPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  djvu::DjvuPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
