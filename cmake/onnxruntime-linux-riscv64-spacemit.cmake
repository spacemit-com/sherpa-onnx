message(STATUS "CMAKE_SYSTEM_NAME: ${CMAKE_SYSTEM_NAME}")
message(STATUS "CMAKE_SYSTEM_PROCESSOR: ${CMAKE_SYSTEM_PROCESSOR}")

if(NOT CMAKE_SYSTEM_NAME STREQUAL Linux)
  message(FATAL_ERROR "This file is for Linux only. Given: ${CMAKE_SYSTEM_NAME}")
endif()

if(NOT CMAKE_SYSTEM_PROCESSOR STREQUAL riscv64)
  message(FATAL_ERROR "This file is for riscv64 only. Given: ${CMAKE_SYSTEM_PROCESSOR}")
endif()

if(NOT BUILD_SHARED_LIBS)
  message(FATAL_ERROR "This file is for building shared libraries. BUILD_SHARED_LIBS: ${BUILD_SHARED_LIBS}, SHERPA_ONNX_ENABLE_SPACEMIT: ${SHERPA_ONNX_ENABLE_SPACEMIT}")
endif()

set(onnxruntime_pkg_name "spacemit-ort.riscv64.2.1.0-a4.tar.gz")
set(onnxruntime_URL  "https://github.com/spacemit-com/spacemit-ep/releases/download/2.1.0-a4/${onnxruntime_pkg_name}")
set(onnxruntime_HASH "SHA256=879030eaf1dc2e1059c58fa65dc51a7dffcaac220865c493d6c0f8e3dccef5dd")

# If you don't have access to the Internet,
# please download onnxruntime to one of the following locations.
# You can add more if you want.
set(possible_file_locations
  $ENV{HOME}/Downloads/${onnxruntime_pkg_name}
  ${CMAKE_SOURCE_DIR}/${onnxruntime_pkg_name}
  ${CMAKE_BINARY_DIR}/${onnxruntime_pkg_name}
  /tmp/${onnxruntime_pkg_name}
  /star-fj/fangjun/download/github/${onnxruntime_pkg_name}
)

foreach(f IN LISTS possible_file_locations)
  if(EXISTS ${f})
    set(onnxruntime_URL  "${f}")
    file(TO_CMAKE_PATH "${onnxruntime_URL}" onnxruntime_URL)
    message(STATUS "Found local downloaded onnxruntime: ${onnxruntime_URL}")
    set(onnxruntime_URL2)
    break()
  endif()
endforeach()

FetchContent_Declare(onnxruntime
  URL
    ${onnxruntime_URL}
    ${onnxruntime_URL2}
  URL_HASH          ${onnxruntime_HASH}
)

FetchContent_GetProperties(onnxruntime)
if(NOT onnxruntime_POPULATED)
  message(STATUS "Downloading onnxruntime from ${onnxruntime_URL}")
  FetchContent_Populate(onnxruntime)
endif()
message(STATUS "onnxruntime is downloaded to ${onnxruntime_SOURCE_DIR}")

# The 2.1 plugin is loaded via the public ORT EP API, not linked into Sherpa.
# Keep the matching ORT and plugin headers and runtime libraries together.
foreach(required_file IN ITEMS
    include/onnxruntime/onnxruntime_cxx_api.h
    include/spacemit_ep/onnxruntime_ep_spacemit_env.h
    lib/libonnxruntime.so
    lib/libonnxruntime_ep_spacemit.so
    lib/libspacemit_core.so)
  if(NOT EXISTS "${onnxruntime_SOURCE_DIR}/${required_file}")
    message(FATAL_ERROR "SpacemiT SDK is missing ${required_file}")
  endif()
endforeach()

add_library(onnxruntime SHARED IMPORTED)
set_target_properties(onnxruntime PROPERTIES
  IMPORTED_LOCATION "${onnxruntime_SOURCE_DIR}/lib/libonnxruntime.so"
  INTERFACE_INCLUDE_DIRECTORIES "${onnxruntime_SOURCE_DIR}/include/onnxruntime;${onnxruntime_SOURCE_DIR}/include/spacemit_ep"
)

file(GLOB onnxruntime_lib_files
  "${onnxruntime_SOURCE_DIR}/lib/libonnxruntime*"
  "${onnxruntime_SOURCE_DIR}/lib/libspacemit_core.so*"
)
install(FILES ${onnxruntime_lib_files} DESTINATION lib)
# libspert.so.1 comes from the separately installed spine-runtime 0.7.6.
