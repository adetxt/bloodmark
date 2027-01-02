// Agents that speak the Agent Client Protocol: OpenCode and Command Code.
#import "chat.h"

@implementation ChatACP {
    NSArray *options;
    BOOL open, legacy, running;
    NSUInteger turns;
}

- (BOOL)knowsRules { return NO; }
- (NSArray<NSString *> *)arguments { return @[@"acp"]; }

- (NSDictionary<NSString *, NSString *> *)settings {
    // OpenCode runs tools without asking unless it is told not to.
    if ([self.agent isEqual:@"OpenCode"])
        return @{@"OPENCODE_CONFIG_CONTENT":@"{\"permission\":{\"*\":\"deny\",\"bloodmark_chat_*\":\"allow\"},\"tools\":{\"*\":false,\"bloodmark_chat_*\":true}}"};
    return @{};
}

- (void)begin {
    NSDictionary *params = @{@"protocolVersion":@1,@"clientCapabilities":@{},@"clientInfo":@{@"name":@"bloodmark",@"version":@"0.4.0"}};
    [self request:@"initialize" params:params then:^(NSDictionary *result, NSString *error) {
        if (error) { chatFail(error); return; }
        if (![result[@"protocolVersion"] isEqual:@1]) { chatFail(@"This agent speaks another version of ACP. Update it."); return; }
        chatVersion(chatString(chatDict(result[@"agentInfo"])[@"version"]));
        NSDictionary *can = chatDict(result[@"agentCapabilities"]);
        NSString *method = nil;
        if (chatDict(can[@"sessionCapabilities"])[@"resume"]) method = @"session/resume";
        else if ([can[@"loadSession"] isEqual:@YES]) method = @"session/load";
        if (self.remote.length && method) [self open:method]; else [self open:@"session/new"];
    }];
}

- (void)open:(NSString *)method {
    BOOL fresh = [method isEqual:@"session/new"];
    NSArray *servers = !self.reader ? @[] : @[@{@"name":chatServer,@"command":self.reader[0],
        @"args":[self.reader subarrayWithRange:NSMakeRange(1,self.reader.count-1)],@"env":@[]}];
    NSMutableDictionary *params = [@{@"cwd":self.directory,@"mcpServers":servers} mutableCopy];
    if (!fresh) params[@"sessionId"] = self.remote;
    [self request:method params:params then:^(NSDictionary *result, NSString *error) {
        // A conversation the agent no longer has starts over.
        if (error && !fresh) { [self open:@"session/new"]; return; }
        if (fresh) self.remote = chatString(result[@"sessionId"]);
        if (error || !self.remote.length) { chatFail(error ?: @"The agent started no conversation. Check that it is signed in."); return; }
        self.resumed = !fresh;
        [self read:result];
        [self restore:@"model"];
    }];
}

static BOOL isEffort(NSString *name) {
    return [@[@"thought_level",@"effort",@"thinking",@"thought",@"reasoning"] containsObject:name];
}

// The model and the effort, from the options of ACP or from the older list of models.
- (void)read:(NSDictionary *)from {
    NSMutableArray *list = [NSMutableArray array];
    for (id value in chatArray(from[@"configOptions"])) {
        NSDictionary *c = chatDict(value);
        NSString *key = chatString(c[@"id"]), *kind = chatString(c[@"category"]);
        NSString *category = [kind isEqual:@"model"] || [key isEqual:@"model"] ? @"model" : isEffort(kind) || isEffort(key) ? @"thought_level" : nil;
        if (!category) continue;
        NSMutableArray *items = [NSMutableArray array];
        for (id group in chatArray(c[@"options"])) {
            for (id entry in chatDict(group)[@"options"] ? chatArray(group[@"options"]) : @[group]) {
                NSDictionary *o = chatDict(entry);
                NSString *id_ = chatString(o[@"value"] ?: o[@"id"]), *name = chatString(o[@"name"]);
                if (id_.length) [items addObject:@{@"name":name.length ? name : id_,@"value":id_}];
            }
        }
        if (items.count) [list addObject:chatOption(key,category,chatString(c[@"currentValue"]),items)];
    }
    NSDictionary *older = chatDict(from[@"models"]);
    if (!list.count && older.count) {
        NSMutableArray *items = [NSMutableArray array];
        for (id m in chatArray(older[@"availableModels"])) {
            NSString *id_ = chatString(chatDict(m)[@"modelId"]), *name = chatString(chatDict(m)[@"name"]);
            if (id_.length) [items addObject:@{@"name":name.length ? name : id_,@"value":id_}];
        }
        legacy = items.count > 0;
        if (legacy) [list addObject:chatOption(@"model",@"model",chatString(older[@"currentModelId"]),items)];
    }
    if (!list.count) return;
    options = list;
    chatOptions(options);
}

- (NSDictionary *)option:(NSString *)category {
    for (NSDictionary *o in options) if ([o[@"category"] isEqual:category]) return o;
    return nil;
}

// Puts back the model and then the effort chosen last, if the agent still offers them.
- (void)restore:(NSString *)category {
    BOOL model = [category isEqual:@"model"];
    NSDictionary *o = [self option:category];
    NSString *kept = chatPreference(self.agent,model ? @"model" : @"effort",model ? nil : [self option:@"model"][@"current"]);
    for (NSDictionary *item in o[@"items"]) {
        if (![item[@"value"] isEqual:kept] || [kept isEqual:o[@"current"]]) continue;
        [self change:o to:kept then:^(NSString *error) { if (model) [self restore:@"thought_level"]; else [self opened]; }];
        return;
    }
    if (model) [self restore:@"thought_level"]; else [self opened];
}

- (void)opened { open = YES; chatReady(); }

- (void)change:(NSDictionary *)o to:(NSString *)value then:(void (^)(NSString *error))then {
    NSString *method = legacy ? @"session/set_model" : @"session/set_config_option";
    NSDictionary *params = legacy ? @{@"sessionId":self.remote,@"modelId":value} : @{@"sessionId":self.remote,@"configId":o[@"key"],@"value":value};
    [self request:method params:params then:^(NSDictionary *result, NSString *error) {
        if (!error) {
            NSMutableArray *next = [NSMutableArray array];
            for (NSDictionary *each in self->options)
                [next addObject:[each[@"key"] isEqual:o[@"key"]] ? chatOption(o[@"key"],o[@"category"],value,o[@"items"]) : each];
            self->options = next;
            if (chatArray(result[@"configOptions"]).count) [self read:result];
        }
        chatOptions(self->options);
        then(error);
    }];
}

- (void)choose:(NSString *)key value:(NSString *)value {
    for (NSDictionary *o in options) {
        if (![o[@"key"] isEqual:key]) continue;
        BOOL model = [o[@"category"] isEqual:@"model"];
        [self change:o to:value then:^(NSString *error) {
            if (error) { chatNotice(error); chatReady(); return; }
            chatPrefer(self.agent,model ? @"model" : @"effort",model ? nil : [self option:@"model"][@"current"],value);
            if (model) [self restore:@"thought_level"]; else chatReady();
        }];
        return;
    }
    chatReady();
}

- (void)prompt:(NSString *)text {
    running = YES;
    NSUInteger mine = ++turns;
    NSDictionary *params = @{@"sessionId":self.remote,@"prompt":@[@{@"type":@"text",@"text":text}]};
    [self request:@"session/prompt" params:params then:^(NSDictionary *result, NSString *error) {
        if (mine != self->turns) return;
        self->running = NO;
        NSString *why = chatString(result[@"stopReason"]);
        if (error) chatEnded(error);
        else if ([why isEqual:@"end_turn"]) chatEnded(nil);
        else if ([why isEqual:@"max_tokens"]) chatEnded(@"The reply was cut off at the model's limit.");
        else if ([why isEqual:@"refusal"]) chatEnded(@"The agent declined to answer.");
        else chatEnded(@"The agent stopped before it finished.");
    }];
}

- (void)interrupt { [self notify:@"session/cancel" params:@{@"sessionId":self.remote}]; }

- (void)event:(NSString *)method params:(NSDictionary *)p {
    if (![method isEqual:@"session/update"] || ![p[@"sessionId"] isEqual:self.remote]) return;
    NSDictionary *u = chatDict(p[@"update"]);
    NSString *type = chatString(u[@"sessionUpdate"]);
    if ([type isEqual:@"config_option_update"]) { if (open) [self read:u]; return; }
    // Loading a conversation plays its old messages back. Those are on screen already.
    if (!running) return;
    if ([type isEqual:@"agent_message_chunk"]) chatText(chatString(chatDict(u[@"content"])[@"text"]));
    else if ([type isEqual:@"agent_thought_chunk"]) chatThought(chatString(chatDict(u[@"content"])[@"text"]));
    else if ([type isEqual:@"tool_call"]) { chatBreak(); [self tool:u]; }
    else if ([type isEqual:@"tool_call_update"]) [self tool:u];
    else if ([type isEqual:@"usage_update"] && [u[@"used"] isKindOfClass:NSNumber.class]) {
        NSDictionary *cost = chatDict(u[@"cost"]);
        NSString *spent = [cost[@"amount"] isKindOfClass:NSNumber.class] && [cost[@"amount"] doubleValue] > 0
            ? [NSString stringWithFormat:@"%.2f %@",[cost[@"amount"] doubleValue],chatString(cost[@"currency"])] : nil;
        chatUsage([u[@"used"] unsignedIntegerValue],[u[@"size"] isKindOfClass:NSNumber.class] ? [u[@"size"] unsignedIntegerValue] : 0,spent);
    }
}

- (void)tool:(NSDictionary *)u {
    NSString *token = chatString(u[@"toolCallId"]), *state = chatString(u[@"status"]);
    BOOL failed = [state isEqual:@"failed"];
    if ([u[@"sessionUpdate"] isEqual:@"tool_call"] || chatString(u[@"title"]).length || chatDict(u[@"rawInput"]).count)
        chatTool(token,chatString(u[@"title"]),u[@"rawInput"]);
    if (failed || [state isEqual:@"completed"]) chatToolDone(token,chatArray(u[@"content"]).count ? u[@"content"] : u[@"rawOutput"],failed);
}

- (NSDictionary *)answer:(NSString *)method params:(NSDictionary *)params {
    if (![method isEqual:@"session/request_permission"]) return nil;
    NSDictionary *call = chatDict(params[@"toolCall"]);
    NSString *tool = chatString(call[@"title"]);
    NSString *wish = chatMayUse(tool) ? @"allow_once" : @"reject_once";
    if (chatMayUse(tool)) chatTool(chatString(call[@"toolCallId"]),tool,call[@"rawInput"]);
    for (id o in chatArray(params[@"options"]))
        if ([chatString(chatDict(o)[@"kind"]) isEqual:wish])
            return @{@"outcome":@{@"outcome":@"selected",@"optionId":chatString(o[@"optionId"])}};
    return @{@"outcome":@{@"outcome":@"cancelled"}};
}
@end
