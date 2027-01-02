// Claude Code, spoken to directly in its stream-json protocol.
#import "chat.h"

@implementation ChatClaude {
    NSArray *models;
    NSString *model;
    NSUInteger sequence;
    NSString *switching, *wanted;
    BOOL streamed;
}

- (BOOL)knowsRules { return YES; }

- (NSArray<NSString *> *)arguments {
    // No tools but those that read the vault, and none of the user's settings, hooks or plugins.
    // --safe-mode would leave out bloodmark's server too.
    NSMutableArray *args = [@[@"-p", @"--output-format", @"stream-json", @"--input-format", @"stream-json",
        @"--include-partial-messages", @"--verbose", @"--permission-prompt-tool", @"stdio", @"--setting-sources", @"",
        @"--strict-mcp-config", @"--thinking-display", @"summarized", @"--tools", @"", @"--system-prompt", chatRules()] mutableCopy];
    if (self.reader) {
        NSDictionary *server = @{@"type":@"stdio",@"command":self.reader[0],@"args":[self.reader subarrayWithRange:NSMakeRange(1,self.reader.count-1)]};
        NSData *config = [NSJSONSerialization dataWithJSONObject:@{@"mcpServers":@{chatServer:server}} options:0 error:nil];
        [args addObjectsFromArray:@[@"--mcp-config",[[NSString alloc] initWithData:config encoding:NSUTF8StringEncoding],
            @"--allowedTools",[@"mcp__" stringByAppendingString:chatServer]]];
    }
    model = chatPreference(self.agent,@"model",nil) ?: @"default";
    NSString *effort = chatPreference(self.agent,@"effort",model);
    if (![model isEqual:@"default"]) [args addObjectsFromArray:@[@"--model",model]];
    if (effort.length && ![effort isEqual:@"default"]) [args addObjectsFromArray:@[@"--effort",effort]];
    if (self.remote.length) [args addObjectsFromArray:@[@"--resume",self.remote]];
    return args;
}

// Otherwise it would have to look for the few tools there are.
- (NSDictionary<NSString *, NSString *> *)settings { return @{@"ENABLE_TOOL_SEARCH":@"false"}; }

- (NSString *)control:(NSDictionary *)request {
    NSString *token = [NSString stringWithFormat:@"bloodmark-%lu",(unsigned long)++sequence];
    [self write:@{@"type":@"control_request",@"request_id":token,@"request":request}];
    return token;
}

- (void)begin {
    self.resumed = self.remote.length > 0;
    [self control:@{@"subtype":@"initialize"}];
}

- (void)showOptions {
    NSMutableArray *names = [NSMutableArray array], *efforts = [NSMutableArray array];
    for (id entry in models) {
        NSDictionary *m = chatDict(entry);
        NSString *value = chatString(m[@"value"]);
        if (!value.length) continue;
        NSString *name = chatString(m[@"displayName"]);
        [names addObject:@{@"name":name.length ? name : value,@"value":value}];
        if (![value isEqual:model]) continue;
        for (id level in chatArray(m[@"supportedEffortLevels"])) {
            NSString *e = chatString([level isKindOfClass:NSDictionary.class] ? level[@"value"] : level);
            if (e.length) [efforts addObject:@{@"name":e.capitalizedString,@"value":e}];
        }
    }
    NSMutableArray *list = [NSMutableArray array];
    if (names.count) [list addObject:chatOption(@"model",@"model",model,names)];
    if (efforts.count) {
        [efforts insertObject:@{@"name":@"Default",@"value":@"default"} atIndex:0];
        [list addObject:chatOption(@"effort",@"thought_level",chatPreference(self.agent,@"effort",model) ?: @"default",efforts)];
    }
    chatOptions(list);
}

- (void)prompt:(NSString *)text {
    streamed = NO;
    [self write:@{@"type":@"user",@"message":@{@"role":@"user",@"content":@[@{@"type":@"text",@"text":text}]}}];
}

- (void)interrupt { [self control:@{@"subtype":@"interrupt"}]; }

- (void)choose:(NSString *)key value:(NSString *)value {
    if ([key isEqual:@"effort"]) {
        // Claude Code reads the effort only when it starts.
        chatPrefer(self.agent,@"effort",model,value);
        chatRestart();
        return;
    }
    wanted = value;
    switching = [self control:@{@"subtype":@"set_model",@"model":value}];
}

- (void)controlled:(NSDictionary *)response {
    NSString *token = chatString(response[@"request_id"]);
    BOOL bad = [response[@"subtype"] isEqual:@"error"];
    if ([token isEqual:@"bloodmark-1"]) {
        if (bad) { chatFail(chatString(response[@"error"])); return; }
        NSDictionary *about = chatDict(response[@"response"]);
        models = chatArray(about[@"models"]);
        chatVersion(chatString(about[@"claude_code_version"]));
        [self showOptions];
        chatReady();
    } else if (switching && [token isEqual:switching]) {
        switching = nil;
        if (bad) { chatNotice(@"That model isn't available."); [self showOptions]; chatReady(); return; }
        NSString *before = chatPreference(self.agent,@"effort",model) ?: @"default";
        model = wanted;
        chatPrefer(self.agent,@"model",nil,model);
        // Each model has its own effort, which a running process can't take over.
        if (![before isEqual:chatPreference(self.agent,@"effort",model) ?: @"default"]) { chatRestart(); return; }
        [self showOptions];
        chatReady();
    }
}

- (void)receive:(NSDictionary *)frame {
    NSString *type = chatString(frame[@"type"]);
    if ([type isEqual:@"control_response"]) {
        [self controlled:chatDict(frame[@"response"])];
    } else if ([type isEqual:@"control_request"]) {
        // Only the tools that read the vault are offered. Whatever else is asked, the answer is no.
        NSDictionary *ask = chatDict(frame[@"request"]);
        BOOL may = [ask[@"subtype"] isEqual:@"can_use_tool"] && chatMayUse(chatString(ask[@"tool_name"]));
        NSDictionary *answer = may ? @{@"behavior":@"allow",@"updatedInput":chatDict(ask[@"input"])}
            : @{@"behavior":@"deny",@"message":@"bloodmark doesn't run this tool."};
        [self write:@{@"type":@"control_response",@"response":@{@"subtype":@"success",
            @"request_id":chatString(frame[@"request_id"]),@"response":answer}}];
    } else if ([type isEqual:@"stream_event"]) {
        NSDictionary *event = chatDict(frame[@"event"]), *delta = chatDict(event[@"delta"]);
        NSString *kind = chatString(delta[@"type"]);
        NSDictionary *block = [event[@"type"] isEqual:@"content_block_start"] ? chatDict(event[@"content_block"]) : @{};
        if ([block[@"type"] isEqual:@"text"]) chatBreak();
        else if ([block[@"type"] isEqual:@"tool_use"]) chatTool(chatString(block[@"id"]),chatString(block[@"name"]),nil);
        else if ([block[@"type"] isEqual:@"thinking"]) chatThought(@"\n\n");
        else if ([kind isEqual:@"text_delta"]) { streamed = YES; chatText(chatString(delta[@"text"])); }
        else if ([kind isEqual:@"thinking_delta"]) chatThought(chatString(delta[@"thinking"]));
    } else if ([type isEqual:@"assistant"]) {
        // The same text again, unless it never came in parts.
        for (id item in chatArray(chatDict(frame[@"message"])[@"content"])) {
            NSString *kind = chatString(chatDict(item)[@"type"]);
            if ([kind isEqual:@"tool_use"]) chatTool(chatString(item[@"id"]),chatString(item[@"name"]),item[@"input"]);
            else if ([kind isEqual:@"text"] && !streamed) { chatBreak(); chatText(chatString(item[@"text"])); }
        }
    } else if ([type isEqual:@"user"]) {
        for (id item in chatArray(chatDict(frame[@"message"])[@"content"]))
            if ([chatDict(item)[@"type"] isEqual:@"tool_result"]) chatToolDone(chatString(item[@"tool_use_id"]),item[@"content"],[item[@"is_error"] isEqual:@YES]);
    } else if ([type isEqual:@"result"]) {
        NSString *session = chatString(frame[@"session_id"]);
        if (session.length) self.remote = session;
        NSDictionary *used = chatDict(frame[@"usage"]);
        NSUInteger total = 0, size = 0;
        for (NSString *key in @[@"input_tokens",@"cache_read_input_tokens",@"cache_creation_input_tokens",@"output_tokens"])
            if ([used[key] isKindOfClass:NSNumber.class]) total += [used[key] unsignedIntegerValue];
        for (id m in chatDict(frame[@"modelUsage"]).allValues) {
            id window = chatDict(m)[@"contextWindow"];
            if ([window isKindOfClass:NSNumber.class]) size = MAX(size,[window unsignedIntegerValue]);
        }
        if (total) chatUsage(total,size,nil);
        if ([frame[@"is_error"] isEqual:@YES] || ![frame[@"subtype"] isEqual:@"success"]) {
            NSString *why = chatString(frame[@"result"]);
            if (!why.length) why = chatString(chatArray(frame[@"errors"]).firstObject);
            chatEnded(why.length ? why : @"Claude Code couldn't finish this reply.");
            return;
        }
        chatEnded(nil);
    }
}
@end
