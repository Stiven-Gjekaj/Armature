#import "AMTest.h"
#import "Counter.h"

AM_TEST(test_counter_counts_the_taps) {
    Counter *counter = [Counter new];
    AM_EQUAL([counter text], @"0 taps");
    [counter add];
    AM_EQUAL([counter text], @"1 tap");
    [counter add];
    AM_EQUAL([counter text], @"2 taps");
    AM_EQUAL_INT(counter.count, 2);
}
