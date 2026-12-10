# The Qt app (Windows; also built on the Mac to design and check its pages). From the project folder:
#   cmake -S src/qt -B build/qt -DCMAKE_PREFIX_PATH=$(brew --prefix qtbase) && cmake --build build/qt
# or simply: make qt
cmake_minimum_required(VERSION 3.21)
project(X52ProQt LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick)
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
    ${ROOT}/src/platform/x52device.cpp ${ROOT}/src/platform/x52input.cpp)
if(APPLE)
    list(APPEND SHARED ${ROOT}/src/app/keyboard.cpp ${ROOT}/src/mac/setup.cpp ${ROOT}/src/mac/usb_mac.cpp
         ${ROOT}/src/mac/hid_mac.cpp ${ROOT}/src/mac/keysend.cpp ${ROOT}/src/mac/xplane.cpp ${ROOT}/src/mac/simlink.cpp)
elseif(WIN32)
    message(FATAL_ERROR "The Windows setup, X-Plane lookup and simulator link (src/win) are not written yet")
endif()

qt_add_executable(X52Pro main.cpp stickmodel.cpp stickmodel.h backdrop.cpp backdrop.h ${SHARED})
target_compile_definitions(X52Pro PRIVATE X52_VERSION="${X52_VERSION}")
# On the Mac it is an app of its own (not the Swift app's identifier, so the two never share settings).
set_target_properties(X52Pro PROPERTIES MACOSX_BUNDLE ON MACOSX_BUNDLE_GUI_IDENTIFIER serbar.x52pro.qt
                      MACOSX_BUNDLE_BUNDLE_NAME "X52 Pro (Qt)" MACOSX_BUNDLE_SHORT_VERSION_STRING ${X52_VERSION})

set(QML Main TopBar Dock CrystalHome ControlCard Bead ColourDisc AxisBar StickPad Icon Look)
list(TRANSFORM QML PREPEND qml/)
list(TRANSFORM QML APPEND .qml)
# Served at the module's root, not under qml/: there the folder's own implicit import would see Look as a plain type
# and hide the module's singleton.
foreach(file ${QML})
    get_filename_component(name ${file} NAME)
    set_source_files_properties(${file} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()
set_source_files_properties(qml/Look.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
qt_add_qml_module(X52Pro
    URI X52Pro
    QML_FILES ${QML}
    RESOURCES
        icons/axes.svg icons/buttons.svg icons/lights.svg icons/alarms.svg icons/clock.svg icons/test.svg
        icons/skins.svg icons/home.svg icons/chevron.svg icons/search.svg icons/undo.svg icons/redo.svg
        icons/play.svg icons/more.svg
)

target_link_libraries(X52Pro PRIVATE Qt6::Quick)
find_package(ZLIB REQUIRED)
target_link_libraries(X52Pro PRIVATE ZLIB::ZLIB)
if(APPLE)
    target_link_libraries(X52Pro PRIVATE "-framework IOKit" "-framework CoreFoundation" "-framework ApplicationServices"
                          "-framework AppKit" objc)
elseif(WIN32)
    target_link_libraries(X52Pro PRIVATE dwmapi hid setupapi ws2_32)
    set_target_properties(X52Pro PROPERTIES WIN32_EXECUTABLE ON)
endif()
