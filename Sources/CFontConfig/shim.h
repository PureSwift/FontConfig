#include <fontconfig/fontconfig.h>

// fontconfig 2.18 declares this only in fcfreetype.h, which includes
// FreeType's headers: a project that imports the installed module needn't
// have those in its search paths. Before 2.18 fontconfig.h declares it too,
// in the same way, and a second declaration does no harm.
FcPublic unsigned int
FcFreeTypeQueryAll (const FcChar8 *file,
                    unsigned int id,
                    FcBlanks *blanks,
                    int *count,
                    FcFontSet *set);
