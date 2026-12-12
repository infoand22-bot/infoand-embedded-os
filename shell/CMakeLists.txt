cmake_minimum_required(VERSION 3.16)
project(infoand_shell VERSION 0.1.0 LANGUAGES C)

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

option(INFOAND_DESKTOP "Build the SDL2 desktop simulator" ON)
option(INFOAND_FBDEV "Build the Linux framebuffer target" OFF)

add_executable(infoand-shell src/main.c src/ui.c)
target_include_directories(infoand-shell PRIVATE include)
target_link_libraries(infoand-shell PRIVATE lvgl::lvgl)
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
