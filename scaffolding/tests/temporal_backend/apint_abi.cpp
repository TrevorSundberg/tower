// LLVM 19 single-word ABI boundary. The bit operations belong to LLVM's APInt.h.
#include <llvm/ADT/APInt.h>
#include <llvm/IR/Constants.h>
#include <new>

#ifndef OWNER_ONLY
extern "C" void apint_width(const llvm::IntegerType *type, unsigned *out,
                            void *frame) {
  *out = type->getBitWidth();
}

extern "C" unsigned apint_construct(void *out, const unsigned *width,
                                    const uint64_t *word, void *frame) {
  unsigned bits = *width;
  if (!bits || bits > llvm::APInt::APINT_BITS_PER_WORD)
    return 0;
  new (out) llvm::APInt(bits, *word);
  return 1;
}

#endif
#ifndef CONSTRUCTOR_ONLY
static thread_local void *active_session;
extern "C" void *apint_session() { return active_session; }
extern "C" void apint_bind(void *session) { active_session = session; }
extern "C" size_t apint_type_bytes() { return sizeof(llvm::IntegerType); }
extern "C" llvm::APInt *apint_open() { return new llvm::APInt(1, 0); }
extern "C" void apint_close(llvm::APInt *value) { delete value; }
extern "C" llvm::ConstantInt *apint_intern(llvm::IntegerType *type,
                                          const llvm::APInt *value) {
  return llvm::ConstantInt::get(type->getContext(), *value);
}
static_assert(sizeof(llvm::APInt) == 16 && alignof(llvm::APInt) == 8);
#endif
