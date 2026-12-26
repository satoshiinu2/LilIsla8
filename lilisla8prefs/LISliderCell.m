#import "LISliderCell.h"
#import <Preferences/PSSpecifier.h>

@interface LISliderCell ()
@property (nonatomic, strong) UILabel *liTitleLabel;
@property (nonatomic, strong) UILabel *liValueLabel;
@end

@implementation LISliderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        _liTitleLabel = [[UILabel alloc] init];
        _liTitleLabel.font = [UIFont systemFontOfSize:16.0];
        _liTitleLabel.textColor = [UIColor labelColor];
        [self.contentView addSubview:_liTitleLabel];

        _liValueLabel = [[UILabel alloc] init];
        _liValueLabel.font = [UIFont systemFontOfSize:16.0];
        _liValueLabel.textColor = [UIColor secondaryLabelColor];
        _liValueLabel.textAlignment = NSTextAlignmentRight;
        [self.contentView addSubview:_liValueLabel];
    }
    return self;
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    [super refreshCellContentsWithSpecifier:specifier];
    self.liTitleLabel.text = specifier.name;
    [self updateValueLabel];
}

- (void)controlChanged:(UIControl *)control {
    [super controlChanged:control];
    [self updateValueLabel];
}

- (void)updateValueLabel {
    UISlider *slider = (UISlider *)self.control;
    self.liValueLabel.text = slider ? [NSString stringWithFormat:@"%.0f", slider.value] : nil;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    CGFloat margin = 16.0;
    CGFloat valueWidth = 56.0;
    self.liTitleLabel.frame = CGRectMake(margin, 5.0, width - 2.0 * margin - valueWidth, 20.0);
    self.liValueLabel.frame = CGRectMake(width - margin - valueWidth, 5.0, valueWidth, 20.0);
    self.control.frame = CGRectMake(margin, 32.0, width - 2.0 * margin, 30.0);
    // The stock title label is unused by this layout; keep it out of
    // the way in case a future iOS starts drawing it again.
    self.titleLabel.frame = CGRectZero;
}

@end
