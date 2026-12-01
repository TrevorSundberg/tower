file(SHA256 "${receipt}" manifest_pin)
configure_file("${entry}" "${client}" @ONLY)
