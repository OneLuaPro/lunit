# ------------------------------------------------------------------------------
# CMake for lunit
# ------------------------------------------------------------------------------
# Setup with Visual Studio 17 2022 generator for x64
# ------------------------------------------------------------------------------
# Visual Studio is a mutlti-configuration generator
# https://stackoverflow.com/questions/24460486/
#
# Basic instructions for out-of-source build
# ------------------------------------------
# mkdir build && cd build
# cmake .. -G "Visual Studio 17 2022" -A x64
# cmake --build . --config Release
# cmake --install . --config Release
# 
# Available architectures (-A ...) are: Win32, x64, ARM, ARM64
#
# Note: As lunit does not comprise any files to be compiled and linked (just
# the documentation to be created and files to be installed) the mention of
# architecture or config is somewhat arbitrary.

# ------------------------------------------------------------------------------
# General definitions
cmake_minimum_required(VERSION 3.23 FATAL_ERROR)

# ------------------------------------------------------------------------------
# find liblua installation and version info
if(NOT LUA_HINTS)
  if(WIN32)
    set(LUA_HINTS "c:/Apps")
  endif()
endif()
find_package(liblua REQUIRED HINTS ${LUA_HINTS})
if(liblua_FOUND)
  message(STATUS "liblua version        : ${liblua_VERSION}")
  message(STATUS "liblua install prefix : ${LIBLUA_INSTALLDIR}")
  message(STATUS "liblua include dir    : ${LIBLUA_INCLUDEDIR}")
  message(STATUS "liblua lib dir        : ${LIBLUA_LIBDIR}")
else()
  message(FATAL_ERROR "Unable to find liblua version ${liblua_VERSION}.")
endif()
# Note: liblua_VERSION is set by find_package() directly. LIBLUA_INSTALLDIR,
# LIBLUA_INCLUDEDIR and LIBLUA_LIBDIR are set by libluaConfigVersion.cmake in
# <prefix>/share/cmake/liblua.

# ------------------------------------------------------------------------------
# Installation prefix directory - automatically set from find_package()
# Needs to be defined before project definition statement - for whatever reason
if(NOT CMAKE_INSTALL_PREFIX)
  set(CMAKE_INSTALL_PREFIX ${LIBLUA_INSTALLDIR})
endif()

# ------------------------------------------------------------------------------
# Project defintion
project(lunit C)

# ------------------------------------------------------------------------------
# Other settings
set(CMAKE_VERBOSE_MAKEFILE OFF)
# "install" also builds, because the documentation has to be created first

# ------------------------------------------------------------------------------
# Setup GNU-alike installatin directories
include (GNUInstallDirs)
set(INSTALL_DOCDIR
  ${CMAKE_INSTALL_DOCDIR} CACHE PATH "Installation directory for documentation")
set(INSTALL_DATAROOTDIR
  ${CMAKE_INSTALL_DATAROOTDIR} CACHE PATH "Installation directory for data")
# Lua-specific installation dirs
set(INSTALL_TOP_LDIR
  ${INSTALL_DATAROOTDIR}/lua/${liblua_VERSION_MAJOR}.${liblua_VERSION_MINOR})

# ------------------------------------------------------------------------------
# Documentation (Pandoc)
# lunit.html is made from README.md. The filter doc/lunit.lua compares it with
# lua/lunit.lua, which also contains the version.
find_program(PANDOC_EXECUTABLE pandoc DOC "Path to pandoc executable")
if(PANDOC_EXECUTABLE)
  file(STRINGS lua/lunit.lua LUNIT_VERSION REGEX "^lunit [0-9.]+$")
  if(NOT LUNIT_VERSION)
    message(FATAL_ERROR "No version found in lua/lunit.lua.")
  endif()
  string(REPLACE "lunit " "" LUNIT_VERSION "${LUNIT_VERSION}")
  message(STATUS "lunit version         : ${LUNIT_VERSION}")
  set(LUNIT_HTML "${PROJECT_BINARY_DIR}/lunit.html")
  add_custom_command(
    OUTPUT "${LUNIT_HTML}"
    COMMAND ${PANDOC_EXECUTABLE} README.md -f gfm -t html5 -s
    --shift-heading-level-by=-1 --toc --toc-depth=2
    --metadata lang=en "--metadata=date:Version ${LUNIT_VERSION}"
    --metadata source=lua/lunit.lua --lua-filter doc/lunit.lua
    --embed-resources --css doc/lunit.css -o "${LUNIT_HTML}"
    DEPENDS README.md lua/lunit.lua doc/lunit.lua doc/lunit.css CMakeLists.txt
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
    COMMENT "Converting README.md to lunit.html"
    VERBATIM
  )
  add_custom_target(lunit_doc ALL DEPENDS "${LUNIT_HTML}")
  install(FILES "${LUNIT_HTML}" DESTINATION ${INSTALL_DOCDIR})
elseif(WIN32)
  message(FATAL_ERROR "Pandoc not found, it is needed to create lunit.html.")
else()
  message(STATUS "Pandoc not found, lunit.html is not created.")
endif()

# ------------------------------------------------------------------------------
# Install lunit files, examples and tests
install(DIRECTORY lua/ DESTINATION ${INSTALL_TOP_LDIR})
install(DIRECTORY examples DESTINATION ${INSTALL_DOCDIR})
install(DIRECTORY test DESTINATION ${INSTALL_DOCDIR})
