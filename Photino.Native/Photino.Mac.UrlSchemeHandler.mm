#ifdef __APPLE__
#import "Photino.Mac.UrlSchemeHandler.h"

@implementation UrlSchemeHandler : NSObject

- (void)webView:(WKWebView *)webView startURLSchemeTask:(id <WKURLSchemeTask>)urlSchemeTask
{ 
    //NSAlert *alert = [[[NSAlert alloc] init] autorelease];
    //[alert setMessageText:@"startURLSchemeTask"];
    //[alert runModal];

    NSURL *url = [[urlSchemeTask request] URL];
    char *urlUtf8 = (char *)[url.absoluteString UTF8String];

    NSMutableString* requestHeaders = [NSMutableString string];
    NSDictionary* requestHeadersIn = [[urlSchemeTask request] allHTTPHeaderFields];
    for (NSString* name in requestHeadersIn)
        [requestHeaders appendFormat:@"%@: %@\r\n", name, [requestHeadersIn objectForKey:name]];

    WebResourceResponse* answer = requestHandler(urlUtf8, (char *)[requestHeaders UTF8String]);

    NSInteger statusCode = answer == NULL || answer->StatusCode == 0 ? 200 : answer->StatusCode;

    NSMutableDictionary* headers = [[[NSMutableDictionary alloc] init] autorelease];

    if (answer != NULL)
    {
        if (answer->ContentType != NULL)
            [headers setObject:[NSString stringWithUTF8String:answer->ContentType] forKey:@"Content-Type"];

        if (answer->Headers != NULL)
        {
            NSString* all = [NSString stringWithUTF8String:answer->Headers];
            for (NSString* line in [all componentsSeparatedByString:@"\r\n"])
            {
                NSRange colon = [line rangeOfString:@":"];
                if (colon.location == NSNotFound)
                    continue;

                NSString* name = [line substringToIndex:colon.location];
                NSString* value = [[line substringFromIndex:colon.location + 1]
                    stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                [headers setObject:value forKey:name];
            }
        }
    }

    NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:url statusCode:statusCode HTTPVersion:nil headerFields:headers];
    [urlSchemeTask didReceiveResponse:response];

    if (answer != NULL)
        [urlSchemeTask didReceiveData:[NSData dataWithBytes:answer->Body length:answer->BodyLength]];

    [urlSchemeTask didFinish];

    if (answer != NULL)
    {
        free(answer->ContentType);
        free(answer->Headers);
        free((void*)answer->Body);
        free(answer);
    }
}

- (void)webView:(WKWebView *)webView stopURLSchemeTask:(id <WKURLSchemeTask>)urlSchemeTask
{

}

@end
#endif