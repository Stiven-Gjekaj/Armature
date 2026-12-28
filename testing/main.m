// Runs each registered test and prints one line for each failure.
// The first argument runs only the tests with this text in their name.
// The exit status is 0 when at least one test ran and all tests passed.

#import "AMTest.h"

typedef struct {
    const char *name;
    AMTestFunction function;
} AMTestEntry;

static AMTestEntry *gTests;
static int gCount;
static int gCapacity;
static int gFailures;
static int gSkipped;
static const char *gCurrent;

void AMTestRegister(const char *name, AMTestFunction function) {
    if (gCount == gCapacity) {
        gCapacity = gCapacity ? gCapacity * 2 : 64;
        gTests = realloc(gTests, sizeof(AMTestEntry) * (size_t)gCapacity);
        if (!gTests) abort();
    }
    gTests[gCount++] = (AMTestEntry){name, function};
}

void AMTestFail(const char *file, int line, NSString *message) {
    gFailures++;
    const char *base = strrchr(file, '/');
    printf("FAIL %s (%s:%d): %s\n", gCurrent, base ? base + 1 : file, line, message.UTF8String);
}

void AMTestSkip(void) {
    gSkipped++;
}

BOOL AMTestIsLive(void) {
    const char *live = getenv("AM_LIVE");
    return live && live[0];
}

BOOL AMTestWait(BOOL *done, NSTimeInterval seconds) {
    NSDate *until = [NSDate dateWithTimeIntervalSinceNow:seconds];
    while (!*done && [until timeIntervalSinceNow] > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    }
    return *done;
}

NSString *AMTestTemporaryDirectory(void) {
    NSString *template = [NSTemporaryDirectory() stringByAppendingPathComponent:@"amtest.XXXXXX"];
    char path[PATH_MAX];
    strlcpy(path, template.fileSystemRepresentation, sizeof(path));
    if (!mkdtemp(path)) return nil;
    return [[NSFileManager defaultManager] stringWithFileSystemRepresentation:path length:strlen(path)];
}

int main(int argc, char **argv) {
    int ran = 0, failed = 0;
    for (int i = 0; i < gCount; i++) {
        if (argc > 1 && !strstr(gTests[i].name, argv[1])) continue;
        @autoreleasepool {
            int before = gFailures;
            gCurrent = gTests[i].name;
            gTests[i].function();
            ran++;
            if (gFailures != before) failed++;
        }
    }
    printf("%d tests, %d failed, %d skipped\n", ran, failed, gSkipped);
    return ran > 0 && failed == 0 ? 0 : 1;
}
