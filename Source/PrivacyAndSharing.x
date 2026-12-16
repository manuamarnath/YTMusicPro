#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

static BOOL YTMUP(NSString *key) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return [dict[key] boolValue];
}

static BOOL shouldBlockTelemetry(void) {
    return YTMUP(@"YTMUltimateIsEnabled") && YTMUP(@"blockTelemetry");
}

static BOOL shouldCleanShareLinks(void) {
    return YTMUP(@"YTMUltimateIsEnabled") && YTMUP(@"cleanShareLinks");
}

static BOOL isTelemetryURL(NSURL *url) {
    if (!url) return NO;
    NSString *abs = url.absoluteString;
    if (!abs) return NO;
    return [abs containsString:@"youtubei/v1/log_event"] ||
           [abs containsString:@"/api/stats/atr"] ||
           [abs containsString:@"/api/stats/qoe"] ||
           [abs containsString:@"/ptracking"];
}

static id YTMProStripTrackingFromItem(id item) {
    if ([item isKindOfClass:[NSURL class]]) {
        NSURL *url = (NSURL *)item;
        NSString *host = url.host.lowercaseString;
        if ([host containsString:@"youtube.com"] || [host containsString:@"youtu.be"]) {
            NSURLComponents *comps = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
            if (comps.queryItems.count > 0) {
                NSMutableArray<NSURLQueryItem *> *filtered = [NSMutableArray array];
                for (NSURLQueryItem *qi in comps.queryItems) {
                    if (![qi.name isEqualToString:@"si"] && ![qi.name isEqualToString:@"feature"]) {
                        [filtered addObject:qi];
                    }
                }
                comps.queryItems = filtered.count > 0 ? filtered : nil;
                return comps.URL ?: url;
            }
        }
    } else if ([item isKindOfClass:[NSString class]]) {
        NSString *str = (NSString *)item;
        if ([str containsString:@"youtube.com"] || [str containsString:@"youtu.be"]) {
            NSURL *parsed = [NSURL URLWithString:str];
            if (parsed) {
                NSURL *cleaned = YTMProStripTrackingFromItem(parsed);
                if ([cleaned isKindOfClass:[NSURL class]]) {
                    return cleaned.absoluteString;
                }
            }
        }
    }
    return item;
}

#pragma mark - Block Telemetry (log_event / stats)
%hook NSURLSession
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request completionHandler:(void (^)(NSData *data, NSURLResponse *response, NSError *error))completionHandler {
    if (shouldBlockTelemetry() && isTelemetryURL(request.URL)) {
        if (completionHandler) {
            dispatch_async(dispatch_get_main_queue(), ^{
                NSHTTPURLResponse *ok = [[NSHTTPURLResponse alloc] initWithURL:request.URL statusCode:204 HTTPVersion:@"HTTP/1.1" headerFields:nil];
                completionHandler([NSData data], ok, nil);
            });
        }
        NSURLRequest *noop = [NSURLRequest requestWithURL:[NSURL URLWithString:@"about:blank"]];
        return %orig(noop, nil);
    }
    return %orig;
}
%end

#pragma mark - Clean Share Links (?si= Stripper)
%hook UIActivityViewController
- (instancetype)initWithActivityItems:(NSArray *)activityItems applicationActivities:(NSArray<__kindof UIActivity *> *)applicationActivities {
    if (!shouldCleanShareLinks() || !activityItems) {
        return %orig;
    }
    NSMutableArray *cleaned = [NSMutableArray arrayWithCapacity:activityItems.count];
    for (id item in activityItems) {
        [cleaned addObject:YTMProStripTrackingFromItem(item)];
    }
    return %orig(cleaned, applicationActivities);
}
%end

%hook UIPasteboard
- (void)setString:(NSString *)string {
    if (shouldCleanShareLinks() && string) {
        %orig(YTMProStripTrackingFromItem(string));
        return;
    }
    %orig;
}

- (void)setURL:(NSURL *)url {
    if (shouldCleanShareLinks() && url) {
        %orig(YTMProStripTrackingFromItem(url));
        return;
    }
    %orig;
}
%end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"blockTelemetry"] == nil) [dict setObject:@(1) forKey:@"blockTelemetry"];
    if (dict[@"cleanShareLinks"] == nil) [dict setObject:@(1) forKey:@"cleanShareLinks"];
    [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];
}
