// What the chat host (chat.m) and its agent drivers share. Everything here runs on one serial
// queue, which owns the agent process and the conversation.
#import <Foundation/Foundation.h>

/// One running agent and the protocol it speaks. A subclass turns frames into the calls below.
@interface ChatDriver : NSObject
@property (nonatomic, copy) NSString *agent, *program, *directory;
/// The agent's own name for the conversation. Set before `launch` to go on with an earlier one.
@property (nonatomic, copy) NSString *remote;
/// The agent remembers the earlier messages, so they needn't be sent again.
@property (nonatomic) BOOL resumed;
/// Starts the server that lets the agent read the vault, or nil without one.
@property (nonatomic, copy) NSArray<NSString *> *reader;
/// The agent took the rules when it started. Otherwise they go with the first message.
@property (nonatomic, readonly) BOOL knowsRules;
@property (nonatomic, readonly) NSArray<NSString *> *arguments;
@property (nonatomic, readonly) NSDictionary<NSString *, NSString *> *settings;
- (NSString *)launchAway:(NSString *)vault environment:(NSDictionary *)environment;
- (void)close;
- (void)write:(NSDictionary *)frame;
- (void)begin;
- (void)receive:(NSDictionary *)frame;
- (void)prompt:(NSString *)text;
- (void)interrupt;
- (void)choose:(NSString *)key value:(NSString *)value;
@end

/// JSON-RPC over lines, which both Codex and ACP agents use.
@interface ChatRPC : ChatDriver
- (void)request:(NSString *)method params:(NSDictionary *)params then:(void (^)(NSDictionary *result, NSString *error))then;
- (void)notify:(NSString *)method params:(NSDictionary *)params;
- (void)event:(NSString *)method params:(NSDictionary *)params;
/// The answer to something the agent asks for, or nil to say that it isn't supported.
- (NSDictionary *)answer:(NSString *)method params:(NSDictionary *)params;
@end

@interface ChatClaude : ChatDriver
@end
@interface ChatCodex : ChatRPC
@end
@interface ChatACP : ChatRPC
@end

// Values from an agent can be of any type, so they are read through these.
NSString *chatString(id x);
NSArray *chatArray(id x);
NSDictionary *chatDict(id x);

/// What agents know bloodmark's own MCP server by. The user may have one called bloodmark.
extern NSString *const chatServer;
/// Whether `name`, as an agent writes it, is one of that server's tools, all of which only read.
BOOL chatMayUse(NSString *name);

// The steps of a turn, which the chat shows folded above the reply.
/// More of what the agent thinks.
void chatThought(NSString *part);
/// The agent uses a tool, or more is known about a use that it told of before under the same `token`.
void chatTool(NSString *token, NSString *name, id input);
/// A tool is done. `output` can have any of the shapes that agents give it.
void chatToolDone(NSString *token, id output, BOOL failed);

NSString *chatRules(void);
NSDictionary *chatOption(NSString *key, NSString *category, NSString *current, NSArray *items);

// What a driver tells the host.
void chatVersion(NSString *version);
void chatReady(void);
void chatOptions(NSArray<NSDictionary *> *options);
void chatText(NSString *part);
/// A new block of text starts, apart from the one before.
void chatBreak(void);
void chatActivity(NSString *what);
void chatNotice(NSString *what);
void chatUsage(NSUInteger used, NSUInteger size, NSString *cost);
/// The turn is over. `error` is nil if it went well.
void chatEnded(NSString *error);
void chatFail(NSString *why);
/// Starts the agent again in the same conversation, for a setting it only reads at the start.
void chatRestart(void);

// Model and effort, remembered for each agent and for each of its models.
NSString *chatPreference(NSString *agent, NSString *category, NSString *model);
void chatPrefer(NSString *agent, NSString *category, NSString *model, NSString *value);
