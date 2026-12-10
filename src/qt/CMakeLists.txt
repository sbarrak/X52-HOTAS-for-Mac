# The Qt app (Windows; also built on the Mac to design and check its pages). From the project folder:
#   cmake -S src/qt -B build/qt -DCMAKE_PREFIX_PATH=$(brew --prefix qtbase) && cmake --build build/qt
cmake_minimum_required(VERSION 3.21)
project(X52ProQt LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2 Widgets Network)
qt_standard_project_setup(REQUIRES 6.5)

set(ROOT ${CMAKE_CURRENT_SOURCE_DIR}/../..)
file(READ ${ROOT}/VERSION X52_VERSION)
string(STRIP "${X52_VERSION}" X52_VERSION)

# The shared C++: core, profiles, the stick and the C bridge the Mac app uses too.
set(CORE weapons profile mfd pages sidepages keys engine catalog xpjoy pagetree pageview axes update manual demo
    search skin refresh callouts squeeze zipfile docxfill)
list(TRANSFORM CORE PREPEND ${ROOT}/src/core/)
list(TRANSFORM CORE APPEND .cpp)
set(SHARED ${CORE}
    ${ROOT}/src/app/bridge.cpp ${ROOT}/src/app/agent.cpp ${ROOT}/src/plugin/store.cpp
    ${ROOT}/src/platform/x52device.cpp ${ROOT}/src/platform/x52input.cpp ${ROOT}/src/platform/setup.cpp
    ${ROOT}/src/platform/simlink.cpp ${ROOT}/src/platform/ed25519.cpp)
if(APPLE)
    list(APPEND SHARED ${ROOT}/src/mac/usb_mac.cpp ${ROOT}/src/mac/hid_mac.cpp ${ROOT}/src/mac/keysend.cpp
         ${ROOT}/src/mac/xplane.cpp)
elseif(WIN32)
    list(APPEND SHARED ${ROOT}/src/win/usb_win.cpp ${ROOT}/src/win/hid_win.cpp ${ROOT}/src/win/keysend.cpp
         ${ROOT}/src/win/xplane.cpp)
endif()

# The QML's doorway to the C bridge, made from bridge.h at build time (tools/gen_qt_bridge.py), so it always offers
# every x52_ call the Mac app has.
find_package(Python3 REQUIRED COMPONENTS Interpreter)
set(BRIDGE_QML ${CMAKE_CURRENT_BINARY_DIR}/x52bridge.h)
add_custom_command(OUTPUT ${BRIDGE_QML}
    COMMAND Python3::Interpreter ${ROOT}/tools/gen_qt_bridge.py ${ROOT}/src/app/bridge.h ${BRIDGE_QML}
    DEPENDS ${ROOT}/tools/gen_qt_bridge.py ${ROOT}/src/app/bridge.h
    COMMENT "Making the QML bridge from bridge.h")

# Windows: the program's icon and version, from the VERSION file.
set(WINRC "")
if(WIN32)
    string(REPLACE "." ";" X52_PARTS ${X52_VERSION})
    list(GET X52_PARTS 0 X52_V1)
    list(GET X52_PARTS 1 X52_V2)
    list(GET X52_PARTS 2 X52_V3)
    configure_file(app.rc.in ${CMAKE_CURRENT_BINARY_DIR}/app.rc @ONLY)
    set(WINRC ${CMAKE_CURRENT_BINARY_DIR}/app.rc)
endif()

qt_add_executable(X52Pro main.cpp host.cpp host.h tray.cpp tray.h updater.cpp updater.h backdrop.cpp backdrop.h ${BRIDGE_QML} ${SHARED} ${WINRC})
target_include_directories(X52Pro PRIVATE ${CMAKE_CURRENT_BINARY_DIR} ${ROOT}/src/app)
target_compile_definitions(X52Pro PRIVATE X52_VERSION="${X52_VERSION}")
# On the Mac it is an app of its own (not the Swift app's identifier, so the two never share settings).
set_target_properties(X52Pro PROPERTIES MACOSX_BUNDLE ON MACOSX_BUNDLE_GUI_IDENTIFIER serbar.x52pro.qt
                      MACOSX_BUNDLE_BUNDLE_NAME "X52 Pro (Qt)" MACOSX_BUNDLE_SHORT_VERSION_STRING ${X52_VERSION})

# Every QML file under qml/, served at the module's root whatever folder it is in: there the folder's own implicit
# import would see a singleton as a plain type and hide the module's. So their names must differ.
file(GLOB_RECURSE QML CONFIGURE_DEPENDS RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} qml/*.qml)
foreach(file ${QML})
    get_filename_component(name ${file} NAME)
    set_source_files_properties(${file} PROPERTIES QT_RESOURCE_ALIAS ${name})
    file(STRINGS ${file} singleton REGEX "^pragma Singleton")
    if(singleton)
        set_source_files_properties(${file} PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
    endif()
endforeach()
file(GLOB ICONS CONFIGURE_DEPENDS RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} icons/*)
# Bytecode only: compiled to C++, a binding drops reads it does not use, so `(App.revision, X52.call())` would no
# longer follow the revision (the core's calls are not reactive; that read is what makes the binding run again).
set_target_properties(X52Pro PROPERTIES QT_QMLCACHEGEN_ARGUMENTS "--only-bytecode")
qt_add_qml_module(X52Pro
    URI X52Pro
    QML_FILES ${QML}
    RESOURCES ${ICONS}
)

# The Military skin's camouflage and weapons (the same pictures the Mac app carries), at qrc:/art/.
qt_add_resources(X52Pro "art" PREFIX "/art" BASE ${ROOT}/assets FILES
    ${ROOT}/assets/military-camouflage-background.png
    ${ROOT}/assets/weapons/missile.png ${ROOT}/assets/weapons/cannon.png ${ROOT}/assets/weapons/bomb.png)

target_link_libraries(X52Pro PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::Widgets Qt6::Network)
find_package(ZLIB REQUIRED)
target_link_libraries(X52Pro PRIVATE ZLIB::ZLIB)
if(APPLE)
    target_link_libraries(X52Pro PRIVATE "-framework IOKit" "-framework CoreFoundation" "-framework ApplicationServices"
                          "-framework AppKit" objc)
elseif(WIN32)
    target_link_libraries(X52Pro PRIVATE dwmapi hid setupapi ws2_32 version)
    set_target_properties(X52Pro PROPERTIES WIN32_EXECUTABLE ON)
endif()
