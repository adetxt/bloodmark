// clang -std=c23 -fobjc-arc -framework Foundation mac/chat_test.m mac/chat_claude.m mac/chat_codex.m mac/chat_acp.m -o /tmp/chat-test && /tmp/chat-test
// The test also plays each agent: the host starts it again in the sandbox under the agent's name.
#import "chat.m"
#include <assert.h>

// ---- The agents

static void say(NSDictionary *object) {
    NSData *data = json(object);
    fwrite(data.bytes,1,data.length,stdout);
    fputc('\n',stdout);
    fflush(stdout);
}
static NSString *const EDIT = @"\n```bloodmark\n[{\"path\":\"Note.md\",\"text\":\"has ```bloodmark in it\"},{\"path\":\"Old\",\"to\":\"New\"},{\"folder\":\"Empty\"}]\n```";
static NSString *const UNCLEAR = @"\n```bloodmark\n[{\"path\":\"Note.md\",\"text\":\"x\",\"to\":\"New.md\"}]\n```";

// Every agent answers "<n>:<what it was sent>", where n counts the turns of this process.
static int claude(NSArray *args) {
    BOOL resumed = [args containsObject:@"--resume"];
    if (resumed && ![args[[args indexOfObject:@"--resume"]+1] isEqual:@"c-1"]) { fputs("No conversation found\n",stderr); return 1; }
    NSUInteger tools = [args indexOfObject:@"--tools"];
    assert(tools != NSNotFound && [args[tools+1] isEqual:@""] && [args containsObject:@"--strict-mcp-config"]);
    // The user's own settings stay out, and only the vault's server is there.
    NSUInteger config = [args indexOfObject:@"--mcp-config"], sources = [args indexOfObject:@"--setting-sources"];
    BOOL asks = ![args containsObject:@"--system-prompt"];
    assert((asks || (config != NSNotFound && [args[config+1] containsString:@"bloodmark_chat"])) && sources != NSNotFound && [args[sources+1] isEqual:@""]);
    NSUInteger effort = [args indexOfObject:@"--effort"];
    int turn = 0;
    char *line = NULL; size_t size = 0; ssize_t n;
    while ((n=getline(&line,&size,stdin))>0) @autoreleasepool {
        NSDictionary *r = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:line length:n] options:0 error:nil];
        NSDictionary *ask = r[@"request"];
        if (ask && [ask[@"subtype"] isEqual:@"interrupt"]) {
            say(@{@"type":@"result",@"subtype":@"error_during_execution",@"is_error":@YES,@"session_id":@"c-1"});
        } else if (ask) {
            if ([ask[@"subtype"] isEqual:@"get_usage"]) {
                say(@{@"type":@"control_response",@"response":@{@"subtype":@"success",@"request_id":r[@"request_id"],@"response":@{@"rate_limits":
                    @{@"five_hour":NSNull.null,@"seven_day":@{@"utilization":@2.6}}}}});
                continue;
            }
            NSDictionary *about = @{@"models":@[@{@"value":@"default",@"displayName":@"Default",@"supportedEffortLevels":@[@"low",@"high"]},@{@"value":@"small",@"displayName":@"Small"}]};
            say(@{@"type":@"control_response",@"response":@{@"subtype":@"success",@"request_id":r[@"request_id"],@"response":about}});
        } else {
            NSString *text = r[@"message"][@"content"][0][@"text"];
            NSDictionary *use = @{@"type":@"tool_use",@"id":@"u1",@"name":@"mcp__bloodmark_chat__search_notes",@"input":@{@"query":@"rome"}};
            say(@{@"type":@"stream_event",@"event":@{@"type":@"content_block_start",@"content_block":@{@"type":@"thinking"}}});
            for (NSString *part in @[@"let me ",@"look"])
                say(@{@"type":@"stream_event",@"event":@{@"type":@"content_block_delta",@"delta":@{@"type":@"thinking_delta",@"thinking":part}}});
            say(@{@"type":@"stream_event",@"event":@{@"type":@"content_block_start",@"content_block":use}});
            say(@{@"type":@"assistant",@"message":@{@"content":@[use]}});
            say(@{@"type":@"user",@"message":@{@"content":@[@{@"type":@"tool_result",@"tool_use_id":@"u1",@"content":@[@{@"type":@"text",@"text":@"Trip.md"}]}]}});
            say(@{@"type":@"stream_event",@"event":@{@"type":@"content_block_start",@"content_block":@{@"type":@"text"}}});
            NSString *back = [NSString stringWithFormat:@"%d:%@%@%@",++turn,resumed ? @"resumed " : @"",effort == NSNotFound ? @"" : args[effort+1],text];
            say(@{@"type":@"stream_event",@"event":@{@"type":@"content_block_delta",@"delta":@{@"type":@"text_delta",@"text":back}}});
            if ([text containsString:@"HANG"]) continue;
            say(@{@"type":@"assistant",@"message":@{@"content":@[@{@"type":@"text",@"text":back}]}});
            say(@{@"type":@"result",@"subtype":@"success",@"session_id":@"c-1",@"usage":@{@"input_tokens":@1500,@"output_tokens":@10}});
        }
    }
    return 0;
}

static int codex(void) {
    int turn = 0;
    BOOL resumed = NO;
    char *line = NULL; size_t size = 0; ssize_t n;
    while ((n=getline(&line,&size,stdin))>0) @autoreleasepool {
        NSDictionary *r = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:line length:n] options:0 error:nil];
        NSString *m = r[@"method"];
        NSDictionary *p = r[@"params"], *result = @{};
        if (!r[@"id"]) continue;
        if ([m isEqual:@"model/list"]) result = @{@"data":@[@{@"model":@"m1",@"displayName":@"M1",@"isDefault":@YES,@"defaultReasoningEffort":@"low",@"supportedReasoningEfforts":@[@{@"reasoningEffort":@"low"},@{@"reasoningEffort":@"high"}]}]};
        if ([m isEqual:@"account/rateLimits/read"]) result = @{@"rateLimits":@{@"primary":@{@"usedPercent":@96,@"windowDurationMins":@300},@"secondary":@{@"usedPercent":@15,@"windowDurationMins":@10080}}};
        if ([m isEqual:@"config/read"]) result = @{@"config":@{@"mcp_servers":@{@"notes":@{}}}};
        if ([m hasPrefix:@"thread/"]) {
            assert([p[@"config"][@"mcp_servers.notes.enabled"] isEqual:@NO] && [p[@"sandbox"] isEqual:@"read-only"] && [p[@"approvalPolicy"] isEqual:@"never"]);
            assert([p[@"config"][@"mcp_servers.bloodmark_chat.command"] isEqual:@"/usr/bin/nc"]);
            resumed = [m isEqual:@"thread/resume"];
            result = @{@"thread":@{@"id":@"x-1"}};
        }
        if ([m isEqual:@"turn/start"]) {
            NSString *t = [NSString stringWithFormat:@"t%d",++turn];
            say(@{@"id":r[@"id"],@"result":@{@"turn":@{@"id":t}}});
            NSString *back = [NSString stringWithFormat:@"%d:%@%@ %@",turn,resumed ? @"resumed " : @"",p[@"effort"],p[@"input"][0][@"text"]];
            say(@{@"method":@"turn/started",@"params":@{@"threadId":@"x-1",@"turn":@{@"id":t}}});
            assert([p[@"summary"] isEqual:@"auto"]);
            for (NSString *part in @[@"let me ",@"look"])
                say(@{@"method":@"item/reasoning/summaryTextDelta",@"params":@{@"threadId":@"x-1",@"turnId":t,@"itemId":@"r",@"summaryIndex":@0,@"delta":part}});
            NSMutableDictionary *use = [@{@"type":@"mcpToolCall",@"id":@"u1",@"server":@"bloodmark_chat",@"tool":@"search_notes",@"arguments":@{@"query":@"rome"}} mutableCopy];
            say(@{@"method":@"item/started",@"params":@{@"threadId":@"x-1",@"turnId":t,@"item":use}});
            use[@"status"] = @"completed";
            use[@"result"] = @{@"content":@[@{@"type":@"text",@"text":@"Trip.md"}]};
            say(@{@"method":@"item/completed",@"params":@{@"threadId":@"x-1",@"turnId":t,@"item":use}});
            say(@{@"method":@"item/agentMessage/delta",@"params":@{@"threadId":@"other",@"turnId":t,@"itemId":@"i",@"delta":@"WRONG"}});
            say(@{@"method":@"item/agentMessage/delta",@"params":@{@"threadId":@"x-1",@"turnId":t,@"itemId":@"i",@"delta":back}});
            say(@{@"method":@"item/completed",@"params":@{@"threadId":@"x-1",@"turnId":t,@"item":@{@"type":@"agentMessage",@"id":@"i",@"text":back}}});
            say(@{@"method":@"item/completed",@"params":@{@"threadId":@"x-1",@"turnId":t,@"item":@{@"type":@"agentMessage",@"id":@"j",@"text":@"second part"}}});
            if (![back containsString:@"HANG"]) say(@{@"method":@"turn/completed",@"params":@{@"threadId":@"x-1",@"turn":@{@"id":t,@"status":@"completed"}}});
            continue;
        }
        say(@{@"id":r[@"id"],@"result":result});
        if ([m isEqual:@"turn/interrupt"]) say(@{@"method":@"turn/completed",@"params":@{@"threadId":@"x-1",@"turn":@{@"id":p[@"turnId"],@"status":@"interrupted"}}});
    }
    return 0;
}

// Stands in for bloodmark's own server: says whether it can see into the vault, and how it was started.
static int server(NSArray *args) {
    BOOL sees = [NSFileManager.defaultManager contentsOfDirectoryAtPath:args[2] error:nil] != nil;
    BOOL reads = [args containsObject:@"--read-only"] && [args containsObject:@"--for-chat"];
    char *line = NULL; size_t size = 0;
    while (getline(&line,&size,stdin)>0) { printf("%s\n",sees && reads ? "sees" : "blind"); fflush(stdout); }
    return 0;
}

// What the vault's server answers an agent, which can't look into the vault itself.
static NSString *lookUp(NSDictionary *from) {
    assert([from[@"name"] isEqual:@"bloodmark_chat"]);
    assert(![NSFileManager.defaultManager contentsOfDirectoryAtPath:NSProcessInfo.processInfo.environment[@"TEST_VAULT"] error:nil]);
    NSTask *task = [NSTask new];
    task.executableURL = [NSURL fileURLWithPath:from[@"command"]];
    task.arguments = from[@"args"];
    NSPipe *in = NSPipe.pipe, *out = NSPipe.pipe;
    task.standardInput = in;
    task.standardOutput = out;
    assert([task launchAndReturnError:nil]);
    // The server has to wait for it.
    [NSThread sleepForTimeInterval:0.1];
    [in.fileHandleForWriting writeData:[@"hello\n" dataUsingEncoding:NSUTF8StringEncoding]];
    NSString *back = [[NSString alloc] initWithData:out.fileHandleForReading.availableData encoding:NSUTF8StringEncoding];
    // The server goes when the agent hangs up.
    [in.fileHandleForWriting closeFile];
    [task waitUntilExit];
    return back;
}

static int acp(void) {
    NSString *found = @"";
    NSString *vaultAt = NSProcessInfo.processInfo.environment[@"TEST_VAULT"];
    assert(vaultAt.length && ![@"oops" writeToFile:[vaultAt stringByAppendingPathComponent:@"Note.md"] atomically:NO encoding:NSUTF8StringEncoding error:nil]);
    int turn = 0;
    BOOL resumed = NO;
    id hanging = nil;
    NSString *effort = @"low";
    char *line = NULL; size_t size = 0; ssize_t n;
    while ((n=getline(&line,&size,stdin))>0) @autoreleasepool {
        NSDictionary *r = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:line length:n] options:0 error:nil];
        NSString *m = r[@"method"];
        NSDictionary *p = r[@"params"], *result = @{};
        void (^update)(NSDictionary *) = ^(NSDictionary *u) { say(@{@"jsonrpc":@"2.0",@"method":@"session/update",@"params":@{@"sessionId":@"a-1",@"update":u}}); };
        if (!m) { assert([r[@"result"][@"outcome"][@"optionId"] isEqual:[r[@"id"] isEqual:@901] ? @"yes" : @"no"]); continue; }
        if ([m isEqual:@"session/new"] || [m isEqual:@"session/load"]) found = lookUp(p[@"mcpServers"][0]);
        if ([m isEqual:@"session/cancel"]) { say(@{@"jsonrpc":@"2.0",@"id":hanging,@"result":@{@"stopReason":@"cancelled"}}); continue; }
        if ([m isEqual:@"initialize"]) result = @{@"protocolVersion":@1,@"agentCapabilities":@{@"loadSession":@YES}};
        if ([m isEqual:@"session/load"]) { resumed = YES; update(@{@"sessionUpdate":@"agent_message_chunk",@"content":@{@"text":@"REPLAYED"}}); }
        if ([m isEqual:@"session/set_config_option"]) effort = p[@"value"];
        if ([m isEqual:@"session/new"] || [m isEqual:@"session/load"] || [m isEqual:@"session/set_config_option"])
            result = @{@"sessionId":@"a-1",@"configOptions":@[@{@"category":@"thought_level",@"id":@"effort",@"currentValue":effort,
                @"options":@[@{@"name":@"High",@"value":@"high"},@{@"name":@"Low",@"value":@"low"}]}]};
        if ([m isEqual:@"session/prompt"]) {
            NSString *text = p[@"prompt"][0][@"text"];
            NSArray *choices = @[@{@"kind":@"allow_once",@"optionId":@"yes"},@{@"kind":@"reject_once",@"optionId":@"no"}];
            // Reading the vault is allowed. A command that only speaks of it isn't.
            say(@{@"jsonrpc":@"2.0",@"id":@901,@"method":@"session/request_permission",@"params":@{@"toolCall":@{@"toolCallId":@"u0",@"title":@"bloodmark_chat_read_note"},@"options":choices}});
            say(@{@"jsonrpc":@"2.0",@"id":@902,@"method":@"session/request_permission",@"params":@{@"toolCall":@{@"title":@"rm bloodmark_chat_read_note"},@"options":choices}});
            if ([text hasSuffix:@"first"]) text = [text stringByAppendingString:found];
            say(@{@"jsonrpc":@"2.0",@"id":@900,@"method":@"session/request_permission",@"params":@{@"options":@[@{@"kind":@"allow_once",@"optionId":@"yes"},@{@"kind":@"reject_once",@"optionId":@"no"}]}});
            update(@{@"sessionUpdate":@"usage_update",@"used":@12000,@"size":@200000,@"cost":@{@"amount":@0.02,@"currency":@"USD"}});
            for (NSString *part in @[@"let me ",@"look"]) update(@{@"sessionUpdate":@"agent_thought_chunk",@"content":@{@"type":@"text",@"text":part}});
            update(@{@"sessionUpdate":@"tool_call",@"toolCallId":@"u1",@"title":@"bloodmark_chat_search_notes",@"status":@"pending",@"rawInput":@{}});
            update(@{@"sessionUpdate":@"tool_call_update",@"toolCallId":@"u1",@"status":@"in_progress",@"rawInput":@{@"query":@"rome"}});
            update(@{@"sessionUpdate":@"tool_call_update",@"toolCallId":@"u1",@"status":@"completed",@"content":@[@{@"type":@"content",@"content":@{@"type":@"text",@"text":@"Trip.md"}}]});
            update(@{@"sessionUpdate":@"agent_message_chunk",@"content":@{@"text":[NSString stringWithFormat:@"%d:%@%@",++turn,resumed ? @"resumed " : @"",text]}});
            if ([text containsString:@"HANG"]) { hanging = r[@"id"]; continue; }
            if ([text hasSuffix:@"Edit"]) update(@{@"sessionUpdate":@"agent_message_chunk",@"content":@{@"text":EDIT}});
            if ([text hasSuffix:@"Unclear"]) update(@{@"sessionUpdate":@"agent_message_chunk",@"content":@{@"text":UNCLEAR}});
            result = @{@"stopReason":@"end_turn"};
        }
        say(@{@"jsonrpc":@"2.0",@"id":r[@"id"],@"result":result});
    }
    return 0;
}

// ---- The window

static void ask(NSDictionary *a) { NSData *data = json(a); bloodmark_chat_send(data.bytes,data.length); }
static NSDictionary *next(NSString *kind) {
    for (int i=0; i<1000; i++) {
        NSUInteger n = bloodmark_chat_poll(NULL,0);
        if (!n) { [NSThread sleepForTimeInterval:0.01]; continue; }
        NSMutableData *data = [NSMutableData dataWithLength:n];
        assert(bloodmark_chat_poll(data.mutableBytes,n) == n);
        NSDictionary *e = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if ([e[@"kind"] isEqual:kind]) return e;
        if ([e[@"kind"] isEqual:@"status"] && [e[@"value"] isEqual:@"Offline"] && [e[@"detail"] length]) NSLog(@"offline: %@",e[@"detail"]);
    }
    NSLog(@"no %@ event came",kind);
    abort();
}
static NSDictionary *latest;
static NSString *turnOf(NSString *text) {
    ask(@{@"kind":@"send",@"key":@"Review",@"value":text,@"notes":@[@{@"path":@"Note.md",@"text":@"before"}],
        @"open":@"Front.md",@"tabs":@[@"Front.md",@"Behind.md"]});
    latest = next(@"done");
    NSString *value = latest[@"value"];
    assert([next(@"status")[@"value"] isEqual:@"Ready"]);
    return value;
}
static void have(BOOL ok, NSString *what) { if (!ok) { NSLog(@"failed: %@",what); abort(); } }

static void conversation(NSString *agent, NSString *at) {
    ask(@{@"kind":@"new",@"value":agent,@"vault":at});
    have([next(@"session")[@"messages"] count] == 0,@"a new chat is empty");
    NSString *one = turnOf(@"first"), *two = turnOf(@"second");
    have([one hasPrefix:@"1:"] && [one containsString:@"Note.md"],one);
    have([one containsString:@"Files open in tabs: [\"Front.md\",\"Behind.md\"]"] && [one containsString:@"file means: [\"Front.md\"]"],one);
    // What it thought and looked up comes with the reply, with each step once.
    NSMutableArray *did = [NSMutableArray array];
    for (NSDictionary *s in latest[@"steps"]) [did addObject:[NSString stringWithFormat:@"%@|%@|%@|%@",s[@"title"],s[@"hint"],s[@"text"],s[@"state"]]];
    NSString *steps = [did componentsJoinedByString:@"\n"];
    have([steps hasSuffix:@"Thought process||let me look|done\nSearch notes|rome|Trip.md|done"],steps);
    have(did.count == ([agent hasSuffix:@"Code"] && ![agent hasPrefix:@"Claude"] ? 3 : 2),steps);
    // The same process and conversation takes the next message, without the earlier ones again.
    if ([agent hasSuffix:@"Code"] && ![agent hasPrefix:@"Claude"]) have([one containsString:@"sees"],@"the agent reads the vault through the server");
    have([two hasPrefix:@"2:"] && ![two containsString:@"Earlier messages"],two);
    have(![one containsString:@"WRONG"],one);
    ask(@{@"kind":@"send",@"key":@"Ask",@"value":@"HANG",@"notes":@[]});
    next(@"chunk");
    ask(@{@"kind":@"stop"});
    have([next(@"stopped")[@"value"] hasPrefix:@"3:"],@"what came before Stop is kept");
    have([next(@"status")[@"value"] isEqual:@"Ready"],@"Stop leaves the agent running");
    have([turnOf(@"after") hasPrefix:@"4:"],@"the conversation goes on after Stop");
    // Leaving for another chat and coming back picks the agent's own conversation up again.
    __block NSString *name;
    dispatch_sync(worker,^{ name = current[@"id"]; });
    ask(@{@"kind":@"new",@"value":agent});
    next(@"session");
    ask(@{@"kind":@"open",@"value":name});
    NSArray *kept = next(@"session")[@"messages"];
    have(kept.count == 8 && [kept[1][@"steps"] count] == did.count,@"all messages are kept, with their steps");
    NSString *back = turnOf(@"back");
    have([back containsString:@"resumed"] && ![back containsString:@"Earlier messages"] && ![back containsString:@"REPLAYED"],back);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc > 1) {
            NSArray *args = NSProcessInfo.processInfo.arguments;
            if ([args[1] isEqual:@"--mcp"]) return server(args);
            return [args[1] isEqual:@"acp"] ? acp() : [args[1] isEqual:@"app-server"] ? codex() : claude(args);
        }
        NSFileManager *fs = NSFileManager.defaultManager;
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
        NSString *at = [dir stringByAppendingPathComponent:@"vault"], *memory = [dir stringByAppendingPathComponent:@"settings"];
        assert([fs createDirectoryAtPath:at withIntermediateDirectories:YES attributes:nil error:nil]);
        NSDictionary *first = @{@"Codex":@[@{@"role":@"You",@"text":@"from before"},@{@"role":@"Codex",@"text":@"yes"}],@"Codex/model":@"m1"};
        assert([json(first) writeToFile:[memory stringByAppendingString:@".chat"] atomically:YES]);
        setenv("TEST_VAULT",at.UTF8String,1);
        // Each agent's command is this program.
        NSString *bin = [dir stringByAppendingPathComponent:@"bin"];
        assert([fs createDirectoryAtPath:bin withIntermediateDirectories:YES attributes:nil error:nil]);
        NSString *self_ = NSBundle.mainBundle.executablePath;
        for (NSString *name in @[@"claude",@"codex",@"opencode",@"commandcode"])
            assert([fs createSymbolicLinkAtPath:[bin stringByAppendingPathComponent:name] withDestinationPath:self_ error:nil]);
        setenv("PATH",[bin stringByAppendingString:@":/usr/bin:/bin"].UTF8String,1);

        // Never the key of whoever runs this.
        commandKeyPath = [dir stringByAppendingPathComponent:@"no-key"];
        NSDictionary *credits = @{@"windowLimits":@{@"fiveHour":@{@"used":@3,@"cap":@4},@"weekly":@{@"used":@1,@"cap":@0}},@"credits":@{@"monthlyCredits":@20}};
        NSArray *month = commandLimits(credits,@{@"data":@{@"status":@"active",@"planId":@"individual_pro_v1-x"}});
        have([month isEqual:@[@{@"label":@"Session (5h)",@"left":@25},@{@"label":@"Monthly",@"left":@25}]],@"Command Code's limits are read");
        have(commandLimits(credits,nil).count == 1 && !commandLimits(nil,nil).count,@"what is missing is left out");

        ask(@{@"kind":@"scan",@"memory":memory});
        assert([next(@"catalog")[@"agents"] count] == 4);
        NSDictionary *was = next(@"session");
        have([was[@"detail"] isEqual:@"Codex"] && [was[@"messages"] count] == 2,@"a chat of the first version is kept");
        have([next(@"sessions")[@"sessions"][0][@"title"] isEqual:@"from before"],@"it has a title");

        for (NSString *agent in @[@"Claude Code",@"Codex",@"OpenCode",@"Command Code"]) conversation(agent,at);

        // Two agents tell how much is left of the plan, in whichever order they answer. The third has no key here.
        ask(@{@"kind":@"limits",@"vault":at});
        NSMutableDictionary *rest = [NSMutableDictionary dictionary];
        for (int i=0; i<3; i++) { NSDictionary *e = next(@"limits"); rest[e[@"value"]] = e[@"limits"]; if ([e[@"value"] isEqual:@"Command Code"]) have([e[@"detail"] hasPrefix:@"Sign in"],@"no key, no request"); }
        have([rest[@"Claude Code"] isEqual:@[@{@"label":@"Weekly (7d)",@"left":@97}]],@"Claude Code's limits are read");
        have([rest[@"Codex"] isEqual:@[@{@"label":@"Session (5h)",@"left":@4},@{@"label":@"Weekly (7d)",@"left":@85}]],@"Codex's limits are read");

        // Edits come apart from the words, and a fence inside a note doesn't end them.
        ask(@{@"kind":@"send",@"key":@"Review",@"value":@"Edit",@"notes":@[]});
        NSDictionary *done = next(@"done");
        have([done[@"edits"][0][@"text"] isEqual:@"has ```bloodmark in it"] && ![done[@"value"] containsString:@"has ```"],@"edits are read");
        have([done[@"edits"][1][@"kind"] isEqual:@"move"] && [done[@"edits"][1][@"to"] isEqual:@"New"] && [done[@"edits"][2][@"kind"] isEqual:@"folder"]
            && [done[@"edits"][2][@"path"] isEqual:@"Empty"],@"so are moves and folders");
        next(@"status");
        have([turnOf(@"Unclear") containsString:@"couldn't be read"] && ![latest[@"edits"] count],@"an item that says two things is refused");

        // A setting is remembered and put back.
        ask(@{@"kind":@"config",@"key":@"effort",@"value":@"high"});
        have([next(@"options")[@"options"][0][@"current"] isEqual:@"high"],@"the effort changes");
        ask(@{@"kind":@"new",@"value":@"Command Code"});
        next(@"session");
        ask(@{@"kind":@"connect"});
        next(@"options");
        have([next(@"options")[@"options"][0][@"current"] isEqual:@"high"],@"the effort comes back");

        // Claude Code takes an effort only when it starts, and keeps its conversation then.
        ask(@{@"kind":@"new",@"value":@"Claude Code"});
        next(@"session");
        turnOf(@"one");
        ask(@{@"kind":@"config",@"key":@"effort",@"value":@"high"});
        have([next(@"status")[@"value"] isEqual:@"Ready"],@"it starts again");
        have([turnOf(@"two") hasPrefix:@"1:resumed high"],@"in the same conversation");

        // A conversation the agent lost starts over with the last messages.
        ask(@{@"kind":@"connect"});
        next(@"status");
        dispatch_sync(worker,^{ closeDriver(); current[@"remote"] = @"gone"; });
        have([turnOf(@"three") containsString:@"Earlier messages"],@"a lost conversation starts over");

        // Another agent can't be reached by a chat that was deleted, and nothing touched the vault.
        __block NSString *name;
        __block NSUInteger count;
        dispatch_sync(worker,^{ name = current[@"id"]; count = sessions().count; });
        ask(@{@"kind":@"forget",@"value":name});
        have([next(@"session")[@"messages"] count] == 0,@"a deleted chat leaves an empty one");
        have([next(@"sessions")[@"sessions"] count] == count-1,@"and is off the list");
        assert([fs contentsOfDirectoryAtPath:at error:nil].count == 0);
        NSNumber *mode = [fs attributesOfItemAtPath:[memory stringByAppendingString:@".chat"] error:nil][NSFilePosixPermissions];
        assert(mode.intValue == 0600);
        __block NSString *left;
        ask(@{@"kind":@"connect"});
        next(@"status");
        dispatch_sync(worker,^{ left = socketPath; });
        assert(left && [fs fileExistsAtPath:left]);
        bloodmark_chat_close();
        assert(![fs fileExistsAtPath:left.stringByDeletingLastPathComponent]);
        assert([fs removeItemAtPath:dir error:nil]);
        puts("chat agents passed");
    }
}
