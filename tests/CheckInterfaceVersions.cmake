# Copyright 2026 Sankhesh Jhaveri
# SPDX-License-Identifier: BSD-3-Clause

# Checks that CHANGELOG.md records the interface version and revision of each shared Slang
# module, and that a release's version number changes as COMPATIBILITY.md says it must when those
# do.
#
#   cmake -DSOURCE_DIR=<checkout> -DVERSION=<project version> -P CheckInterfaceVersions.cmake
#
# CHANGELOG names another changelog than SOURCE_DIR's, and INTERFACES gives the interfaces in
# place of reading them from SOURCE_DIR/shaders: both are for this script's own tests.

set(_modules shading hooks surface volume intersect)
set(_prefix "Module interfaces: ")

if(NOT CHANGELOG)
  set(CHANGELOG "${SOURCE_DIR}/CHANGELOG.md")
endif()

function(_fail)
  string(CONCAT _text ${ARGV})
  message(FATAL_ERROR "${CHANGELOG}: ${_text}")
endfunction()

# "shading 3.0, hooks 2.1" -> <out>_shading_version, <out>_shading_revision, ...
function(_parse_interfaces text out)
  foreach(_module IN LISTS _modules)
    if(NOT text MATCHES "(^|, )${_module} ([0-9]+)\\.([0-9]+)(,|$)")
      _fail("'${_prefix}${text}.' does not give ${_module} as <version>.<revision>")
    endif()
    set(${out}_${_module}_version "${CMAKE_MATCH_2}" PARENT_SCOPE)
    set(${out}_${_module}_revision "${CMAKE_MATCH_3}" PARENT_SCOPE)
  endforeach()
endfunction()

# What the modules declare.
if(NOT INTERFACES)
  set(_parts "")
  foreach(_module IN LISTS _modules)
    string(SUBSTRING "${_module}" 0 1 _initial)
    string(SUBSTRING "${_module}" 1 -1 _rest)
    string(TOUPPER "${_initial}" _initial)
    set(_stem "k${_initial}${_rest}Interface")
    file(READ "${SOURCE_DIR}/shaders/slangkit_${_module}.slang" _source)
    foreach(_kind IN ITEMS Version Revision)
      if(NOT _source MATCHES "public static const int ${_stem}${_kind} = ([0-9]+);")
        message(FATAL_ERROR "slangkit_${_module}.slang does not declare ${_stem}${_kind}")
      endif()
      set(_${_kind} "${CMAKE_MATCH_1}")
    endforeach()
    list(APPEND _parts "${_module} ${_Version}.${_Revision}")
  endforeach()
  list(JOIN _parts ", " INTERFACES)
endif()
set(_expected "${_prefix}${INTERFACES}.")

# The newest two sections of the changelog that record the interfaces: this one and the release
# before it.
file(STRINGS "${CHANGELOG}" _lines)
set(_headings "")
set(_recorded "")
set(_heading "")
set(_sections 0)
foreach(_line IN LISTS _lines)
  if(_line MATCHES "^## +(.*)$")
    set(_heading "${CMAKE_MATCH_1}")
    math(EXPR _sections "${_sections} + 1")
  elseif(_heading AND _line MATCHES "^${_prefix}(.*)\\.$")
    if(_sections GREATER 1 AND NOT _headings)
      break()
    endif()
    list(APPEND _headings "${_heading}")
    list(APPEND _recorded "${CMAKE_MATCH_1}")
    set(_heading "")
    list(LENGTH _headings _count)
    if(_count EQUAL 2)
      break()
    endif()
  endif()
endforeach()

list(LENGTH _headings _count)
if(_count EQUAL 0)
  _fail("the newest section has no line for the module interfaces. Add:\n  ${_expected}")
endif()
list(GET _headings 0 _current_heading)
list(GET _recorded 0 _current_recorded)
if(NOT "${_prefix}${_current_recorded}." STREQUAL _expected)
  _fail("section '${_current_heading}' records\n  ${_prefix}${_current_recorded}.\n"
    "but the modules declare\n  ${_expected}")
endif()
if(_count LESS 2)
  message(STATUS "No earlier release records its module interfaces: nothing to compare")
  return()
endif()

list(GET _headings 1 _previous_heading)
list(GET _recorded 1 _previous_recorded)
_parse_interfaces("${_current_recorded}" _current)
_parse_interfaces("${_previous_recorded}" _previous)

set(_broke "")
set(_added "")
foreach(_module IN LISTS _modules)
  set(_now "${_current_${_module}_version}.${_current_${_module}_revision}")
  set(_then "${_previous_${_module}_version}.${_previous_${_module}_revision}")
  if(_now VERSION_LESS _then)
    _fail("${_module} goes back from ${_then} in '${_previous_heading}' to ${_now}")
  endif()
  if(_current_${_module}_version GREATER _previous_${_module}_version)
    list(APPEND _broke "${_module}")
  elseif(_current_${_module}_revision GREATER _previous_${_module}_revision)
    list(APPEND _added "${_module}")
  endif()
endforeach()

# Only a release has a version number to check: an unreleased section keeps the last one.
if(NOT _current_heading MATCHES "^([0-9]+)\\.([0-9]+)\\.([0-9]+)")
  return()
endif()
set(_release "${CMAKE_MATCH_1}.${CMAKE_MATCH_2}.${CMAKE_MATCH_3}")
set(_major "${CMAKE_MATCH_1}")
set(_minor "${CMAKE_MATCH_2}")
if(VERSION AND NOT VERSION VERSION_EQUAL _release)
  _fail("the newest section is ${_release}, but CMakeLists.txt has version ${VERSION}")
endif()
if(NOT _previous_heading MATCHES "^([0-9]+)\\.([0-9]+)\\.([0-9]+)")
  _fail("cannot read a version from the section '${_previous_heading}'")
endif()
set(_before "${CMAKE_MATCH_1}.${CMAKE_MATCH_2}.${CMAKE_MATCH_3}")
set(_before_major "${CMAKE_MATCH_1}")
set(_before_minor "${CMAKE_MATCH_2}")

# Before 1.0 a break needs a new minor version and an addition a new patch version. From 1.0 on
# they need a new major and a new minor version.
set(_new_major FALSE)
set(_new_minor FALSE)
if(_major GREATER _before_major)
  set(_new_major TRUE)
  set(_new_minor TRUE)
elseif(_major EQUAL _before_major AND _minor GREATER _before_minor)
  set(_new_minor TRUE)
endif()

list(JOIN _broke ", " _broke_names)
list(JOIN _added ", " _added_names)
if(_broke)
  if(_major EQUAL 0 AND NOT _new_minor)
    _fail("the interface version of ${_broke_names} went up since ${_before}, so ${_release} "
      "must be a new minor version")
  elseif(_major GREATER 0 AND NOT _new_major)
    _fail("the interface version of ${_broke_names} went up since ${_before}, so ${_release} "
      "must be a new major version")
  endif()
elseif(_added)
  if(_major EQUAL 0 AND NOT _release VERSION_GREATER _before)
    _fail("the interface revision of ${_added_names} went up since ${_before}, so ${_release} "
      "must be a new patch version")
  elseif(_major GREATER 0 AND NOT _new_minor)
    _fail("the interface revision of ${_added_names} went up since ${_before}, so ${_release} "
      "must be a new minor version")
  endif()
endif()
