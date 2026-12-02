fontconfig_add_c_module(CFontConfig fontconfig)

fontconfig_add_library(FontConfig)
target_link_libraries(FontConfig PUBLIC
  CFontConfig)
