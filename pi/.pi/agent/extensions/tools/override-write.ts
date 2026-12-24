import {
    createWriteToolDefinition,
    type AgentToolResult,
    type AgentToolUpdateCallback,
    type ExtensionToolContext,
    type Theme,
    type WriteToolInput,
} from "@earendil-works/pi-coding-agent";
import { wrapTextWithAnsi } from "@earendil-works/pi-tui";
import { component, shortenPath } from "./shared";
import type { SandboxAPI } from "./sandbox-shared";
import { getToolViewMode, type ToolViewMode } from "./tool-view-mode";

type WriteRenderArgs = WriteToolInput & { file_path?: string };

type WriteRenderState = {
    lastCallMode?: ToolViewMode;
};

type WriteRenderCall = NonNullable<
    ReturnType<typeof createWriteToolDefinition>["renderCall"]
>;
type WriteRenderContext = Omit<Parameters<WriteRenderCall>[2], "state"> & {
    state: WriteRenderState;
};

function renderMinimalWriteCall(args: WriteRenderArgs, theme: Theme) {
    const rawPath = args.file_path ?? args.path;
    const path = rawPath ? shortenPath(rawPath.replace(/^@/, "")) : "...";
    const pathDisplay = rawPath
        ? theme.fg("accent", path)
        : theme.fg("toolOutput", "...");
    const title = `${theme.fg("toolTitle", theme.bold("write"))} ${pathDisplay}`;
    return component((width) => wrapTextWithAnsi(title, width));
}

export function createWriteOverride(sandbox: SandboxAPI) {
    const builtinWrite = createWriteToolDefinition(process.cwd());

    return {
        execute(
            toolCallId: string,
            params: WriteToolInput,
            signal: AbortSignal | undefined,
            onUpdate: AgentToolUpdateCallback<undefined> | undefined,
            ctx: ExtensionToolContext,
        ): Promise<AgentToolResult<undefined>> {
            return createWriteToolDefinition(sandbox.translatePath(ctx.cwd), {
                operations: sandbox.getOps().write,
            }).execute(toolCallId, params, signal, onUpdate, ctx);
        },

        renderCall(
            args: WriteRenderArgs,
            theme: Theme,
            context: WriteRenderContext,
        ) {
            const mode = getToolViewMode();
            const state = context.state;
            const lastCallMode = state.lastCallMode;
            state.lastCallMode = mode;

            if (mode === "minimal") {
                return renderMinimalWriteCall(args, theme);
            }

            return builtinWrite.renderCall!(args, theme, {
                ...context,
                expanded: mode === "expanded",
                lastComponent:
                    lastCallMode && lastCallMode !== "minimal"
                        ? context.lastComponent
                        : undefined,
            });
        },
    };
}
