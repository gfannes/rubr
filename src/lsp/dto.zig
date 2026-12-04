const std = @import("std");

// Data Transfer Objects for LSP
// https://microsoft.github.io/language-server-protocol/specifications/lsp/3.17/specification/#responseMessage

pub const String = []const u8;

pub const Request = struct {
    pub const Params = struct {
        capabilities: ?std.json.Value = null,
        clientInfo: ?ClientInfo = null,
        processId: ?usize = null,
        rootPath: ?String = null,
        rootUri: ?String = null,
        workspaceFolders: ?[]WorkspaceFolder = null,
        textDocument: ?TextDocumentItem = null,
        query: ?String = null,
        contentChanges: ?[]ContentChange = null,
        position: ?Position = null,
        context: ?ReferenceContext = null,
        range: ?Range = null,
        command: ?String = null,
        arguments: ?[]const String = null,
        event: ?Event = null,
    };

    jsonrpc: String,
    method: String,
    params: ?Params = null,
    id: ?i32 = null,

    pub fn is(self: Request, method: String) bool {
        return std.mem.eql(u8, method, self.method);
    }
};

// {"capabilities":{"textDocument":{"diagnostic":{"dynamicRegistration":false,"relatedDocumentSupport":true},"formatting":{"dynamicRegistration":false},"hover":{"contentFormat":["markdown"]},"inlayHint":{"dynamicRegistration":false},"publishDiagnostics":{"tagSupport":{"valueSet":[1,2]},"versionSupport":true},"rename":{"dynamicRegistration":false,"honorsChangeAnnotations":false,"prepareSupport":true},"signatureHelp":{"signatureInformation":{"activeParameterSupport":true,"documentationFormat":["markdown"],"parameterInformation":{"labelOffsetSupport":true}}}},"window":{"showDocument":{"support":true},"workDoneProgress":true},"workspace":{"applyEdit":true,"configuration":true,"diagnostic":{"refreshSupport":true},"didChangeConfiguration":{"dynamicRegistration":false},"didChangeWatchedFiles":{"dynamicRegistration":true,"relativePatternSupport":false},"executeCommand":{"dynamicRegistration":false},"fileOperations":{"didRename":true,"willRename":true},"inlayHint":{"refreshSupport":false},"symbol":{"dynamicRegistration":false},"workspaceEdit":{"documentChanges":true,"failureHandling":"abort","normalizesLineEndings":false,"resourceOperations":["create","rename","delete"]},"workspaceFolders":true}},"clientInfo":{"name":"helix","version":"25.07.1 (8de22be5)"},"processId":17329,"rootPath":"/Users/geertf","rootUri":null,"workspaceFolders":[]}

// Generic Response with injected, optional Result
// &todo: Add support for 'error'
pub fn Response(Result: type) type {
    return struct {
        jsonrpc: String = "2.0",
        id: i32,
        result: ?*const Result,
    };
}

pub const InitializeResult = struct {
    capabilities: ServerCapabilities,
    serverInfo: ServerInfo,
};

pub const ReferenceContext = struct {
    includeDeclaration: ?bool = null,
    triggerCharacter: ?String = null,
    triggerKind: ?u32 = null,
    diagnostics: ?[]Diagnostic = null,
};

pub const Position = struct {
    line: u32 = 0,
    character: u32 = 0,
};

pub const Range = struct {
    start: Position = .{},
    end: Position = .{},
};

pub const Event = struct {
    added: []WorkspaceFolder = &.{},
    removed: []WorkspaceFolder = &.{},
};

pub const DocumentSymbol = struct {
    name: String = &.{},
    kind: u32 = 7,
    range: Range = .{},
    selectionRange: Range = .{},
};

pub const WorkspaceSymbol = struct {
    name: String = &.{},
    kind: u32 = 7,
    location: Location = .{},
    containerName: ?String = null,
    score: ?f32 = null,
};

pub const Location = struct {
    uri: String = &.{},
    range: Range = .{},
};

pub const TextDocumentItem = struct {
    uri: String,
    languageId: ?String = null,
    version: ?i32 = null,
    text: ?String = null,
};

pub const WorkspaceFolder = struct {
    name: String,
    uri: String,
};

pub const ContentChange = struct {
    range: ?Range = null,
    text: String,
};

pub const ClientInfo = struct {
    name: String,
    version: String,
};

pub const CompletionItem = struct {
    label: String,
    kind: u32,
};

pub const Diagnostic = struct {
    range: Range,
    message: String,
};

pub const Command = struct {
    title: String,
    command: String,
    arguments: ?[]const String = null,
};

pub const ClientCapabilities = struct {
    pub const General = struct {
        positionEncodings: []String,
    };
    pub const TextDocument = struct {
        pub const ResolveSupport = struct {
            properties: []String,
        };
        pub const TagSupport = struct {
            valueSet: []i64,
        };
        pub const CodeAction = struct {
            pub const CodeActionLiteralSupport = struct {
                pub const CodeActionKind = struct {
                    valueSet: []String,
                };
                codeActionKind: CodeActionKind,
            };
            codeActionLiteralSupport: CodeActionLiteralSupport,
            dataSupport: bool,
            disabledSupport: bool,
            isPreferredSupport: bool,
            resolveSupport: ResolveSupport,
        };
        pub const Completion = struct {
            pub const CompletionItem = struct {
                deprecatedSupport: bool,
                insertReplaceSupport: bool,
                resolveSupport: ResolveSupport,
                snippetSupport: bool,
                tagSupport: TagSupport,
            };
            pub const CompletionItemKind = struct {
                // valueSet: []String = &.{},
            };
            completionItem: Completion.CompletionItem,
            completionItemKind: CompletionItemKind,
        };
        pub const Formatting = struct {
            dynamicRegistration: bool,
        };
        pub const Hover = struct {
            contentFormat: []String,
        };
        pub const InlayHint = struct {
            dynamicRegistration: bool,
        };
        pub const PublishDiagnostics = struct {
            tagSupport: TagSupport,
            versionSupport: bool,
        };
        pub const Rename = struct {
            dynamicRegistration: bool,
            honorsChangeAnnotations: bool,
            prepareSupport: bool,
        };
        pub const SignatureHelp = struct {
            pub const SignatureInformation = struct {
                pub const ParameterInformation = struct {
                    labelOffsetSupport: bool,
                };
                activeParameterSupport: bool,
                documentationFormat: []String,
                parameterInformation: ParameterInformation,
            };
            signatureInformation: SignatureInformation,
        };
        pub const TextDocumentDiagnostic = struct {
            dynamicRegistration: bool,
            relatedDocumentSupport: bool,
        };

        codeAction: CodeAction,
        completion: Completion,
        formatting: Formatting,
        hover: Hover,
        inlayHint: InlayHint,
        publishDiagnostics: PublishDiagnostics,
        rename: Rename,
        signatureHelp: SignatureHelp,
        diagnostic: ?TextDocumentDiagnostic = null,
    };
    pub const Window = struct {
        pub const ShowDocument = struct {
            support: bool,
        };
        workDoneProgress: bool,
        showDocument: ?ShowDocument = null,
    };

    general: General,
    textDocument: TextDocument,
    window: Window,
    workspace: Workspace,
    pub const Workspace = struct {
        pub const DidChangeConfiguration = struct {
            dynamicRegistration: bool,
        };
        pub const DidChangeWatchedFiles = struct {
            dynamicRegistration: bool,
            relativePatternSupport: bool,
        };
        pub const ExecuteCommand = struct {
            dynamicRegistration: bool,
        };
        pub const FileOperations = struct {
            didRename: bool,
            willRename: bool,
        };
        pub const InlayHint = struct {
            refreshSupport: bool,
        };
        pub const Symbol = struct {
            dynamicRegistration: bool,
        };
        pub const WorkspaceEdit = struct {
            documentChanges: bool,
            failureHandling: String,
            normalizesLineEndings: bool,
            resourceOperations: []String,
        };
        pub const WorkspaceDiagnostic = struct {
            refreshSupport: bool,
        };

        applyEdit: bool,
        configuration: bool,
        didChangeConfiguration: DidChangeConfiguration,
        didChangeWatchedFiles: DidChangeWatchedFiles,
        executeCommand: ExecuteCommand,
        fileOperations: FileOperations,
        inlayHint: InlayHint,
        symbol: Symbol,
        workspaceEdit: WorkspaceEdit,
        workspaceFolders: bool,
        diagnostic: ?WorkspaceDiagnostic = null,
    };
};

pub const ServerCapabilities = struct {
    pub const Workspace = struct {
        pub const WorkspaceFolders = struct {
            supported: bool,
        };

        workspaceFolders: ?WorkspaceFolders = null,
    };
    pub const TextDocumentSyncOptions = struct {
        openClose: ?bool = true,
        change: ?u32 = 2,
        save: ?struct { includeText: bool = false } = null,
    };
    pub const CompletionOptions = struct {
        triggerCharacters: ?[]const String = null,
    };
    pub const ExecuteCommandOptions = struct {
        commands: []const String,
    };

    textDocumentSync: ?TextDocumentSyncOptions = null,
    completionProvider: ?CompletionOptions = null,
    documentSymbolProvider: ?bool = null,
    workspaceSymbolProvider: ?bool = null,
    declarationProvider: ?bool = null,
    definitionProvider: ?bool = null,
    typeDefinitionProvider: ?bool = null,
    implementationProvider: ?bool = null,
    referencesProvider: ?bool = null,
    codeActionProvider: ?bool = null,
    executeCommandProvider: ?ExecuteCommandOptions = null,
    workspace: ?Workspace = null,
};

pub const ServerInfo = struct {
    name: ?String = null,
    version: ?String = null,
};
