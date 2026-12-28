#import "MainViewController.h"
#import "Counter.h"

@interface MainViewController ()
@property (nonatomic, strong) Counter *counter;
@property (nonatomic, strong) UILabel *label;
@end

@implementation MainViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleDisplayName"];
    self.view.backgroundColor = [UIColor whiteColor];
    self.counter = [Counter new];

    CGFloat width = self.view.bounds.size.width;
    self.label = [[UILabel alloc] initWithFrame:CGRectMake(20, 60, width - 40, 40)];
    self.label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.label.textAlignment = NSTextAlignmentCenter;
    self.label.font = [UIFont boldSystemFontOfSize:28];
    self.label.text = [self.counter text];
    [self.view addSubview:self.label];

    UIButton *button = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    button.frame = CGRectMake(20, 120, width - 40, 44);
    button.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [button setTitle:@"Tap" forState:UIControlStateNormal];
    [button addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:button];
}

- (void)tap {
    [self.counter add];
    self.label.text = [self.counter text];
}

@end
