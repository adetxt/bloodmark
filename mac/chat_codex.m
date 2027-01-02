// Codex, spoken to directly through `codex app-server`.
#import "chat.h"

@implementation ChatCodex {
    NSArray *models;
    NSString *model, *effort, *turn, *item, *thought;
    NSMutableDictionary *off;
    BOOL stopping, running;
}

- (BOOL)knowsRules { return YES; }

- (NSArray<NSString *> *)arguments {
    NSMutableArray *args = [@[@"app-server",@"--stdio"] mutableCopy];
    for (NSString *feature in @[@"apps",@"plugins",@"hooks",@"shell_tool",@"unified_exec",@"browser_use",@"computer_use",@"image_generation"])
        [args addObjectsFromArray:@[@"-c",[NSString stringWithFormat:@"features.%@=false",feature]]];
    return args;
}

- (void)begin {
    [self request:@"initialize" params:@{@"clientInfo":@{@"name":@"bloodmark",@"version":@"0.4.0"}} then:^(NSDictionary *result, NSString *error) {
        if (error) { chatFail(error); return; }
        NSArray *agent = [[chatString(result[@"userAgent"]) componentsSeparatedByString:@" "].firstObject componentsSeparatedByString:@"/"];
        if (agent.count == 2) chatVersion(agent[1]);
        [self notify:@"initialized" params:@{}];
        [self request:@"model/list" params:@{@"limit":@50} then:^(NSDictionary *list, NSString *trouble) {
            self->models = chatArray(list[@"data"]);
            [self pickModel];
            [self readConfig];
        }];
    }];
}

- (NSDictionary *)modelNamed:(NSString *)name {
    for (id m in models) if (name.length && [chatDict(m)[@"model"] isEqual:name]) return m;
    return nil;
}

- (void)pickModel {
    NSDictionary *m = [self modelNamed:chatPreference(self.agent,@"model",nil)];
    for (id each in models) if (!m && [chatDict(each)[@"isDefault"] isEqual:@YES]) m = each;
    if (!m) m = chatDict(models.firstObject);
    model = chatString(m[@"model"]);
    [self pickEffort];
}

- (NSArray *)efforts {
    NSMutableArray *out = [NSMutableArray array];
    for (id e in chatArray([self modelNamed:model][@"supportedReasoningEfforts"])) {
        NSString *value = chatString(chatDict(e)[@"reasoningEffort"]);
        if (value.length) [out addObject:@{@"name":value.capitalizedString,@"value":value}];
    }
    return out;
}

- (void)pickEffort {
    NSString *kept = chatPreference(self.agent,@"effort",model);
    effort = chatString([self modelNamed:model][@"defaultReasoningEffort"]);
    for (NSDictionary *e in [self efforts]) if ([e[@"value"] isEqual:kept]) effort = kept;
}

- (void)showOptions {
    NSMutableArray *names = [NSMutableArray array], *list = [NSMutableArray array];
    for (id m in models) {
        NSString *value = chatString(chatDict(m)[@"model"]), *name = chatString(chatDict(m)[@"displayName"]);
        if (value.length && ![chatDict(m)[@"hidden"] isEqual:@YES]) [names addObject:@{@"name":name.length ? name : value,@"value":value}];
    }
    if (names.count) [list addObject:chatOption(@"model",@"model",model,names)];
    if ([self efforts].count) [list addObject:chatOption(@"effort",@"thought_level",effort,[self efforts])];
    chatOptions(list);
}

// The user's own MCP servers would start with every thread and could reach past the sandbox
// through a program that is already running, so each is switched off by name.
- (void)readConfig {
    [self request:@"config/read" params:@{@"includeLayers":@NO} then:^(NSDictionary *result, NSString *error) {
        if (error) { chatFail([@"Couldn't read Codex's settings: " stringByAppendingString:error]); return; }
        self->off = [NSMutableDictionary dictionary];
        for (NSString *name in chatDict(chatDict(result[@"config"])[@"mcp_servers"]))
            self->off[[NSString stringWithFormat:@"mcp_servers.%@.enabled",name]] = @NO;
        if (self.reader) {
            NSString *own = [@"mcp_servers." stringByAppendingString:chatServer];
            self->off[[own stringByAppendingString:@".command"]] = self.reader[0];
            self->off[[own stringByAppendingString:@".args"]] = [self.reader subarrayWithRange:NSMakeRange(1,self.reader.count-1)];
            // All it can do is read, and nobody is there to ask.
            self->off[[own stringByAppendingString:@".default_tools_approval_mode"]] = @"approve";
        }
        [self open:self.remote.length > 0];
    }];
}

- (void)open:(BOOL)resume {
    NSMutableDictionary *params = [@{@"cwd":self.directory,@"approvalPolicy":@"never",@"sandbox":@"read-only",
        @"developerInstructions":chatRules(),@"config":off} mutableCopy];
    if (model.length) params[@"model"] = model;
    if (resume) { params[@"threadId"] = self.remote; params[@"excludeTurns"] = @YES; }
    [self request:resume ? @"thread/resume" : @"thread/start" params:params then:^(NSDictionary *result, NSString *error) {
        // A conversation Codex no longer has starts over. The host sends its last messages along.
        if (error && resume) { self.remote = nil; [self open:NO]; return; }
        NSString *thread = chatString(chatDict(result[@"thread"])[@"id"]);
        if (error || !thread.length) { chatFail(error ?: @"Codex started no conversation. Check that it is signed in."); return; }
        self.remote = thread;
        self.resumed = resume;
        [self showOptions];
        chatReady();
    }];
}

- (void)prompt:(NSString *)text {
    turn = item = thought = nil;
    stopping = NO;
    running = YES;
    NSMutableDictionary *params = [@{@"threadId":self.remote,@"summary":@"auto",@"input":@[@{@"type":@"text",@"text":text}]} mutableCopy];
    if (model.length) params[@"model"] = model;
    if (effort.length) params[@"effort"] = effort;
    [self request:@"turn/start" params:params then:^(NSDictionary *result, NSString *error) {
        if (error) { [self end:error]; return; }
        [self started:chatString(chatDict(result[@"turn"])[@"id"])];
    }];
}

- (void)end:(NSString *)error {
    if (!running) return;
    running = NO;
    turn = nil;
    chatEnded(error);
}

- (void)started:(NSString *)name {
    if (turn || !name.length || !running) return;
    turn = name;
    if (stopping) [self interrupt];
}

- (void)interrupt {
    stopping = YES;
    if (turn) [self request:@"turn/interrupt" params:@{@"threadId":self.remote,@"turnId":turn} then:^(NSDictionary *result, NSString *error) {}];
}

- (void)choose:(NSString *)key value:(NSString *)value {
    if ([key isEqual:@"model"]) { model = value; chatPrefer(self.agent,@"model",nil,value); [self pickEffort]; }
    else { effort = value; chatPrefer(self.agent,@"effort",model,value); }
    // Both go with the next message.
    [self showOptions];
    chatReady();
}

- (void)event:(NSString *)method params:(NSDictionary *)p {
    NSString *thread = chatString(p[@"threadId"]);
    if (thread.length && ![thread isEqual:self.remote]) return;
    NSDictionary *about = chatDict(p[@"turn"]);
    NSString *of = chatString(p[@"turnId"] ?: about[@"id"]);
    if ([method isEqual:@"turn/started"]) { [self started:of]; return; }
    if (of.length && ![of isEqual:turn]) return;
    if ([method isEqual:@"item/agentMessage/delta"]) {
        [self from:chatString(p[@"itemId"])];
        chatText(chatString(p[@"delta"]));
    } else if ([method hasPrefix:@"item/reasoning/"]) {
        // Each part of a thought has a number, and a new one is apart from the last.
        NSString *part = [NSString stringWithFormat:@"%@/%@/%@",method,p[@"itemId"],p[@"summaryIndex"] ?: p[@"contentIndex"]];
        NSString *words = chatString(p[@"delta"]);
        if (words.length && ![part isEqual:thought]) { thought = part; chatThought(@"\n\n"); }
        chatThought(words);
    } else if ([method isEqual:@"item/started"]) {
        NSDictionary *begun = chatDict(p[@"item"]);
        if ([begun[@"type"] isEqual:@"mcpToolCall"]) chatTool(chatString(begun[@"id"]),
            [NSString stringWithFormat:@"%@_%@",chatString(begun[@"server"]),chatString(begun[@"tool"])],begun[@"arguments"]);
    } else if ([method isEqual:@"item/completed"]) {
        NSDictionary *done = chatDict(p[@"item"]);
        NSString *name = chatString(done[@"id"]);
        if ([done[@"type"] isEqual:@"mcpToolCall"]) {
            NSDictionary *error = chatDict(done[@"error"]);
            chatToolDone(name,error.count ? error : done[@"result"],error.count || [done[@"status"] isEqual:@"failed"]);
        }
        // Text that never came in parts.
        if ([done[@"type"] isEqual:@"agentMessage"] && ![name isEqual:item]) { [self from:name]; chatText(chatString(done[@"text"])); }
    } else if ([method isEqual:@"thread/tokenUsage/updated"]) {
        NSDictionary *usage = chatDict(p[@"tokenUsage"]);
        id used = chatDict(usage[@"last"])[@"totalTokens"], size = usage[@"modelContextWindow"];
        if ([used isKindOfClass:NSNumber.class])
            chatUsage([used unsignedIntegerValue],[size isKindOfClass:NSNumber.class] ? [size unsignedIntegerValue] : 0,nil);
    } else if ([method isEqual:@"turn/completed"]) {
        NSString *state = chatString(about[@"status"]), *why = chatString(chatDict(about[@"error"])[@"message"]);
        [self end:[state isEqual:@"completed"] ? nil : why.length ? why : @"Codex couldn't finish this reply."];
    }
}

- (void)from:(NSString *)name {
    if ([name isEqual:item]) return;
    item = name;
    chatBreak();
}

- (NSDictionary *)answer:(NSString *)method params:(NSDictionary *)params {
    if ([method hasSuffix:@"/requestApproval"] && ![method containsString:@"permissions"]) return @{@"decision":@"decline"};
    if ([method isEqual:@"mcpServer/elicitation/request"]) return @{@"action":@"decline"};
    return nil;
}
@end
