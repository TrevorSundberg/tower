# ld records the import archives and objects it consumed. Record the runtime
# source selected for this executable alongside its compiled object.
string(REPLACE " " "\\ " target "${pe}")
string(REPLACE " " "\\ " input "${runtime}")
file(APPEND "${pe}.d" "\n${target}: ${input}\n")
