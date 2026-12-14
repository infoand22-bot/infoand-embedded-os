cmake_minimum_required(VERSION 3.16)
project(infoand_shell VERSION 0.2.0 LANGUAGES C)

option(INFOAND_DESKTOP "Build the SDL2 desktop simulator" ON)
option(INFOAND_FBDEV "Build the Linux framebuffer target" OFF)
option(INFOAND_USE_SYSTEM_LVGL "Link LVGL from the target sysroot" OFF)
option(INFOAND_TESTS "Build the host tests" OFF)

if(INFOAND_USE_SYSTEM_LVGL)
  find_path(LVGL_INCLUDE_DIR lvgl.h PATH_SUFFIXES lvgl REQUIRED)
  find_library(LVGL_LIBRARY NAMES lvgl REQUIRED)
  add_library(lvgl::lvgl UNKNOWN IMPORTED)
  set_target_properties(lvgl::lvgl PROPERTIES
    IMPORTED_LOCATION "${LVGL_LIBRARY}"
    INTERFACE_INCLUDE_DIRECTORIES "${LVGL_INCLUDE_DIR}"
    INTERFACE_COMPILE_DEFINITIONS "LV_CONF_INCLUDE_SIMPLE"
  )
else()
  include(FetchContent)
  set(FETCHCONTENT_UPDATES_DISCONNECTED ON)
  set(LV_CONF_PATH "${CMAKE_CURRENT_SOURCE_DIR}/lv_conf.h" CACHE STRING "" FORCE)
  set(LV_CONF_BUILD_DISABLE_THORVG_INTERNAL ON CACHE BOOL "" FORCE)
  set(LV_CONF_BUILD_DISABLE_EXAMPLES ON CACHE BOOL "" FORCE)
  set(LV_CONF_BUILD_DISABLE_DEMOS ON CACHE BOOL "" FORCE)

  FetchContent_Declare(lvgl
    GIT_REPOSITORY https://github.com/lvgl/lvgl.git
    GIT_TAG v9.2.2
    GIT_SHALLOW TRUE
  )
  FetchContent_MakeAvailable(lvgl)
endif()

set(INFOAND_UI_SOURCES
  src/ui.c
  src/sys.c
  src/fonts/infoand_font_14.c
  src/fonts/infoand_font_16.c
  src/fonts/infoand_font_20.c
  src/fonts/infoand_font_24.c
)
add_executable(infoand-shell src/main.c ${INFOAND_UI_SOURCES})
target_include_directories(infoand-shell PRIVATE include)
target_link_libraries(infoand-shell PRIVATE lvgl::lvgl m)
target_compile_features(infoand-shell PRIVATE c_std_11)
target_compile_options(infoand-shell PRIVATE -Wall -Wextra -Wpedantic)

if(INFOAND_DESKTOP)
  find_package(SDL2 REQUIRED)
  target_compile_definitions(infoand-shell PRIVATE INFOAND_DESKTOP=1)
  target_link_libraries(infoand-shell PRIVATE SDL2::SDL2)
elseif(INFOAND_FBDEV)
  target_compile_definitions(infoand-shell PRIVATE INFOAND_FBDEV=1)
else()
  message(FATAL_ERROR "Select INFOAND_DESKTOP=ON or INFOAND_FBDEV=ON")
endif()

if(INFOAND_TESTS)
  enable_testing()

  add_executable(test-sys tests/test_sys.c src/sys.c)
  target_include_directories(test-sys PRIVATE include)
  target_compile_options(test-sys PRIVATE -Wall -Wextra)
  add_test(NAME sys COMMAND test-sys)

  add_executable(test-ui tests/test_ui.c ${INFOAND_UI_SOURCES})
  target_include_directories(test-ui PRIVATE include)
  target_link_libraries(test-ui PRIVATE lvgl::lvgl m)
  add_test(NAME ui COMMAND test-ui)
endif()

install(TARGETS infoand-shell RUNTIME DESTINATION bin)
