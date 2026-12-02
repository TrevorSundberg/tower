// The Darwin linker synthesizes these symbols for -sectcreate. Tower borrows
// this range directly from the read-only segment of the loaded executable.
extern const unsigned char start[] __asm("section$start$__TEXT$__tower_metallib");
extern const unsigned char end[] __asm("section$end$__TEXT$__tower_metallib");
const unsigned char *word_library_start(void) { return start; }
const unsigned char *word_library_end(void) { return end; }

extern void tower_main(void);
int main(void) { @autoreleasepool { tower_main(); } return 0; }
