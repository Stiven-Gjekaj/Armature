#import "AMHTTPSLog.h"

static void (^AMHandler)(NSString *);

void AMSetHTTPSLogHandler(void (^handler)(NSString *line)) {
    AMHandler = [handler copy];
}

void AMHTTPSLog(NSString *format, ...) {
    if (!AMHandler) return;
    va_list arguments;
    va_start(arguments, format);
    AMHandler([[NSString alloc] initWithFormat:format arguments:arguments]);
    va_end(arguments);
}
