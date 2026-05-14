cmake_minimum_required(VERSION 3.16)

project(QCefViewApp VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# 添加 CEF 沙箱选项（默认 OFF）
option(USE_SANDBOX "Enable CEF Sandbox" OFF)
option(BUILD_STATIC "Build QCefView as static library" OFF)

# Windows 特定配置
if(WIN32)
    # 禁用沙箱（Windows 下通常需要关闭）
    set(USE_SANDBOX OFF CACHE BOOL "Disable sandbox on Windows" FORCE)
    add_definitions(-D_WIN32_WINNT=0x602)  # Windows 8+
endif()

find_package(QT NAMES Qt6 Qt5 REQUIRED COMPONENTS Widgets)
find_package(Qt${QT_VERSION_MAJOR} REQUIRED COMPONENTS Widgets)

# 添加 QCefView 子模块
add_subdirectory(thirdparty/QCefView)

# 强制移除 QCefView 及其依赖的 /WX 标志
if(MSVC)
    # 针对 QCefView 目标
    if(TARGET QCefView)
        target_compile_options(QCefView PRIVATE /WX-)
    endif()

    # 针对 CefViewCore 目标
    if(TARGET CefViewCore)
        target_compile_options(CefViewCore PRIVATE /WX-)
    endif()
endif()

set(SOURCES
    main.cpp
    MainWindow.cpp
    CefViewWidget.cpp
    DownloadManager.cpp
)

set(HEADERS
    mainwindow.h
    CefViewWidget.h
    DownloadManager.h
)

set(UIS
    MainWindow.ui
)

set(PROJECT_SOURCES
    ${SOURCES}
    ${HEADERS}
    ${UIS}
)

if(${QT_VERSION_MAJOR} GREATER_EQUAL 6)
    qt_add_executable(QCefViewApp
        MANUAL_FINALIZATION
        ${PROJECT_SOURCES}
    )
# Define target properties for Android with Qt 6 as:
#    set_property(TARGET QCefView APPEND PROPERTY QT_ANDROID_PACKAGE_SOURCE_DIR
#                 ${CMAKE_CURRENT_SOURCE_DIR}/android)
# For more information, see https://doc.qt.io/qt-6/qt-add-executable.html#target-creation
else()
    if(ANDROID)
        add_library(QCefViewApp SHARED
            ${PROJECT_SOURCES}
        )
# Define properties for Android with Qt 5 after find_package() calls as:
#    set(ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android")
    else()
        add_executable(QCefViewApp
            ${PROJECT_SOURCES}
        )
    endif()
endif()

set_target_properties(QCefViewApp PROPERTIES
    AUTOMOC ON
    AUTOUIC ON
    AUTORCC ON
)

target_link_libraries(QCefViewApp PRIVATE
    Qt${QT_VERSION_MAJOR}::Widgets
    QCefView  # 添加 QCefView 库
    ${CEF_LIBS}
)

target_include_directories(QCefViewApp PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/QCefView/include
)

# 手动定位 CEF 的 include 目录
file(GLOB_RECURSE CEF_VERSION_H "${CMAKE_BINARY_DIR}/_deps/cefviewcore-src-*/dep/cef_binary_*/include/cef_version.h")
if(CEF_VERSION_H)
    get_filename_component(CEF_INCLUDE_DIR "${CEF_VERSION_H}" DIRECTORY)
        target_include_directories(QCefViewApp PRIVATE "${CEF_INCLUDE_DIR}")
    message(STATUS "Found CEF include: ${CEF_INCLUDE_DIR}")

    get_filename_component(CEF_ROOT_DIR "${CEF_INCLUDE_DIR}" DIRECTORY)
        target_include_directories(QCefViewApp PRIVATE "${CEF_ROOT_DIR}")
    message(STATUS "Found CEF root to include: ${CEF_ROOT_DIR}")
else()
    message(WARNING "Could not auto-find CEF include. Custom scheme handler will not compile.")
endif()

# Windows 下添加 post-build 命令复制 CEF 运行时文件
if(WIN32)
    # 查找 windeployqt
    get_target_property(_qmake_executable Qt${QT_VERSION_MAJOR}::qmake IMPORTED_LOCATION)
    if(_qmake_executable)
        get_filename_component(_qt_bin_dir "${_qmake_executable}" DIRECTORY)
    endif()
    find_program(WINDEPLOYQT windeployqt HINTS "${_qt_bin_dir}")

    # 部署命令
    add_custom_command(TARGET QCefViewApp POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E echo "Deploying QCefViewApp..."

        COMMAND ${CMAKE_COMMAND} -E echo "Copying QCefView libraries..."
        COMMAND ${CMAKE_COMMAND} -E copy_directory
            $<TARGET_FILE_DIR:QCefView>
            $<TARGET_FILE_DIR:QCefViewApp>

        COMMAND ${CMAKE_COMMAND} -E echo "Copying web resources..."
        COMMAND ${CMAKE_COMMAND} -E copy_directory
            ${CMAKE_CURRENT_SOURCE_DIR}/webres
            $<TARGET_FILE_DIR:QCefViewApp>/webres

        COMMAND ${CMAKE_COMMAND} -E echo "Deploying Qt dependencies..."
        COMMAND ${WINDEPLOYQT}
            --no-svg
            --no-translations
            --no-compiler-runtime
            $<TARGET_FILE:QCefViewApp>

        COMMAND ${CMAKE_COMMAND} -E echo "Deployment completed: $<TARGET_FILE_DIR:QCefViewApp>"
        VERBATIM
    )
endif()

# 设置输出目录
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/output/$<CONFIG>/bin)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/output/$<CONFIG>/bin)
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/output/$<CONFIG>/lib)

# Qt for iOS sets MACOSX_BUNDLE_GUI_IDENTIFIER automatically since Qt 6.1.
# If you are developing for iOS or macOS you should consider setting an
# explicit, fixed bundle identifier manually though.
if(${QT_VERSION} VERSION_LESS 6.1.0)
  set(BUNDLE_ID_OPTION MACOSX_BUNDLE_GUI_IDENTIFIER com.example.QCefView)
endif()
set_target_properties(QCefViewApp PROPERTIES
    ${BUNDLE_ID_OPTION}
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

include(GNUInstallDirs)
install(TARGETS QCefViewApp
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

if(QT_VERSION_MAJOR EQUAL 6)
    qt_finalize_executable(QCefViewApp)
endif()
