# Additional clean files
cmake_minimum_required(VERSION 3.16)

if("${CONFIG}" STREQUAL "" OR "${CONFIG}" STREQUAL "Debug")
  file(REMOVE_RECURSE
  "CMakeFiles\\QCefView_autogen.dir\\AutogenUsed.txt"
  "CMakeFiles\\QCefView_autogen.dir\\ParseCache.txt"
  "QCefView_autogen"
  )
endif()
