// The log of the https module. It has no output until the app gives a
// handler, for example a function that writes to the log file of the app.

#import <Foundation/Foundation.h>

// Set the handler one time, before the first request. It can run on each thread.
void AMSetHTTPSLogHandler(void (^handler)(NSString *line));

void AMHTTPSLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
