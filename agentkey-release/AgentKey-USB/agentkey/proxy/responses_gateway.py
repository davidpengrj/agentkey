#!/usr/bin/env python3
import argparse
import json
import os
import sys
import time
import uuid
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


REASONING_BY_CALL_ID = {}
MAX_REASONING_CACHE = 2000


def now_s() -> int:
    return int(time.time())


def response_id() -> str:
    return "resp_" + uuid.uuid4().hex


def item_id(prefix: str) -> str:
    return prefix + "_" + uuid.uuid4().hex[:24]


def remember_reasoning(call_id: str, reasoning_content: str):
    if not call_id or not reasoning_content:
        return
    if len(REASONING_BY_CALL_ID) >= MAX_REASONING_CACHE:
        REASONING_BY_CALL_ID.clear()
    REASONING_BY_CALL_ID[call_id] = reasoning_content


def read_text_content(content) -> str:
    if content is None:
        return ""
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        parts = []
        for part in content:
            if isinstance(part, str):
                parts.append(part)
            elif isinstance(part, dict):
                text = part.get("text") or part.get("content") or ""
                if text:
                    parts.append(str(text))
        return "\n".join(parts)
    return str(content)


def responses_input_to_messages(body: dict):
    messages = []
    instructions = body.get("instructions")
    if instructions:
        messages.append({"role": "system", "content": str(instructions)})

    inp = body.get("input")
    if isinstance(inp, str):
        messages.append({"role": "user", "content": inp})
        return messages

    if not isinstance(inp, list):
        messages.append({"role": "user", "content": ""})
        return messages

    for entry in inp:
        if isinstance(entry, str):
            messages.append({"role": "user", "content": entry})
            continue
        if not isinstance(entry, dict):
            continue

        etype = entry.get("type")
        if etype == "function_call_output":
            messages.append({
                "role": "tool",
                "tool_call_id": entry.get("call_id") or entry.get("id") or item_id("call"),
                "content": read_text_content(entry.get("output")),
            })
            continue

        role = entry.get("role")
        if role in {"user", "assistant", "system", "developer"}:
            chat_role = "system" if role == "developer" else role
            messages.append({"role": chat_role, "content": read_text_content(entry.get("content"))})
            continue

        if etype == "message":
            chat_role = entry.get("role") or "user"
            chat_role = "system" if chat_role == "developer" else chat_role
            messages.append({"role": chat_role, "content": read_text_content(entry.get("content"))})
            continue

        if etype == "function_call":
            call_id = entry.get("call_id") or entry.get("id") or item_id("call")
            message = {
                "role": "assistant",
                "content": "",
                "tool_calls": [{
                    "id": call_id,
                    "type": "function",
                    "function": {
                        "name": entry.get("name") or "tool",
                        "arguments": entry.get("arguments") or "{}",
                    },
                }],
            }
            reasoning_content = REASONING_BY_CALL_ID.get(call_id)
            if reasoning_content:
                message["reasoning_content"] = reasoning_content
            messages.append(message)

    if not messages:
        messages.append({"role": "user", "content": ""})
    return messages


def responses_tools_to_chat_tools(tools):
    if not isinstance(tools, list):
        return None
    out = []
    for tool in tools:
        if not isinstance(tool, dict):
            continue
        if tool.get("type") != "function":
            continue
        out.append({
            "type": "function",
            "function": {
                "name": tool.get("name") or tool.get("function", {}).get("name"),
                "description": tool.get("description") or tool.get("function", {}).get("description", ""),
                "parameters": tool.get("parameters") or tool.get("function", {}).get("parameters") or {},
            },
        })
    return out or None


def build_chat_request(body: dict, force_stream: bool) -> dict:
    req = {
        "model": body.get("model") or os.environ.get("AGENTKEY_MODEL") or "custom-model",
        "messages": responses_input_to_messages(body),
        "stream": force_stream,
    }

    for key in ("temperature", "top_p", "presence_penalty", "frequency_penalty", "reasoning_effort"):
        if key in body:
            req[key] = body[key]

    if "max_output_tokens" in body:
        req["max_tokens"] = body["max_output_tokens"]
    elif "max_tokens" in body:
        req["max_tokens"] = body["max_tokens"]

    tools = responses_tools_to_chat_tools(body.get("tools"))
    if tools:
        req["tools"] = tools
        if body.get("tool_choice"):
            req["tool_choice"] = body["tool_choice"]

    return req


def output_message(text: str, forced_id=None) -> dict:
    return {
        "id": forced_id or item_id("msg"),
        "type": "message",
        "status": "completed",
        "role": "assistant",
        "content": [{
            "type": "output_text",
            "text": text or "",
            "annotations": [],
        }],
    }


def output_tool_call(tool_call: dict) -> dict:
    fn = tool_call.get("function") or {}
    args = fn.get("arguments") or "{}"
    if not isinstance(args, str):
        args = json.dumps(args, ensure_ascii=False)
    return {
        "id": item_id("fc"),
        "type": "function_call",
        "status": "completed",
        "call_id": tool_call.get("id") or item_id("call"),
        "name": fn.get("name") or "tool",
        "arguments": args,
    }


def chat_to_response(body: dict, chat: dict) -> dict:
    rid = response_id()
    choice = (chat.get("choices") or [{}])[0]
    message = choice.get("message") or {}
    output = []
    reasoning_content = message.get("reasoning_content")
    for tool_call in message.get("tool_calls") or []:
        remember_reasoning(tool_call.get("id"), reasoning_content)
        output.append(output_tool_call(tool_call))
    content = message.get("content")
    if content or not output:
        output.append(output_message(content or ""))

    usage = chat.get("usage") or {}
    return {
        "id": rid,
        "object": "response",
        "created_at": now_s(),
        "status": "completed",
        "model": body.get("model") or chat.get("model"),
        "output": output,
        "parallel_tool_calls": True,
        "tool_choice": body.get("tool_choice") or "auto",
        "tools": body.get("tools") or [],
        "usage": {
            "input_tokens": usage.get("prompt_tokens", 0),
            "output_tokens": usage.get("completion_tokens", 0),
            "total_tokens": usage.get("total_tokens", 0),
        },
    }


def sse(event: str, data: dict) -> bytes:
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    return f"event: {event}\ndata: {payload}\n\n".encode("utf-8")


def sse_done() -> bytes:
    return b"data: [DONE]\n\n"


class Proxy(BaseHTTPRequestHandler):
    server_version = "AgentKeyResponsesGateway/0.1"

    def log_message(self, fmt, *args):
        sys.stderr.write("%s - %s\n" % (self.log_date_time_string(), fmt % args))

    def send_json(self, status: int, obj: dict):
        data = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path in {"/health", "/v1/health"}:
            self.send_json(200, {"ok": True})
            return
        if self.path.rstrip("/") in {"/v1/models", "/models"}:
            model = os.environ.get("AGENTKEY_MODEL") or "custom-model"
            self.send_json(200, {
                "object": "list",
                "data": [
                    {"id": model, "object": "model", "owned_by": os.environ.get("AGENTKEY_PROVIDER", "agentkey")},
                ],
            })
            return
        self.send_json(404, {"error": {"message": "not found"}})

    def do_HEAD(self):
        if self.path.rstrip("/") in {"/v1", "/v1/responses", "/responses"}:
            self.send_response(200)
            self.end_headers()
            return
        self.send_response(404)
        self.end_headers()

    def do_POST(self):
        if self.path.rstrip("/") not in {"/v1/responses", "/responses"}:
            self.send_json(404, {"error": {"message": "not found"}})
            return

        api_key = os.environ.get("AGENTKEY_API_KEY")
        if not api_key:
            self.send_json(401, {"error": {"message": "AGENTKEY_API_KEY is not set"}})
            return

        try:
            length = int(self.headers.get("content-length", "0"))
            body = json.loads(self.rfile.read(length) or b"{}")
        except Exception as exc:
            self.send_json(400, {"error": {"message": f"invalid JSON: {exc}"}})
            return

        wants_stream = bool(body.get("stream"))
        if wants_stream:
            self.handle_stream(body, api_key)
        else:
            self.handle_json(body, api_key)

    def provider_request(self, body: dict, api_key: str, stream: bool):
        base = os.environ.get("AGENTKEY_API_BASE_URL", "https://api.deepseek.com/v1").rstrip("/")
        if base.endswith("/chat/completions"):
            url = base
        else:
            url = base + "/chat/completions"
        data = json.dumps(build_chat_request(body, stream), ensure_ascii=False).encode("utf-8")
        req = urllib.request.Request(
            url,
            data=data,
            method="POST",
            headers={
                "authorization": f"Bearer {api_key}",
                "content-type": "application/json",
                "accept": "text/event-stream" if stream else "application/json",
            },
        )
        return urllib.request.urlopen(req, timeout=600)

    def handle_json(self, body: dict, api_key: str):
        try:
            with self.provider_request(body, api_key, stream=False) as resp:
                chat = json.loads(resp.read() or b"{}")
            self.send_json(200, chat_to_response(body, chat))
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode("utf-8", errors="replace")
            self.send_json(exc.code, {"error": {"message": detail}})
        except Exception as exc:
            self.send_json(500, {"error": {"message": str(exc)}})

    def handle_stream(self, body: dict, api_key: str):
        rid = response_id()

        self.send_response(200)
        self.send_header("content-type", "text/event-stream")
        self.send_header("cache-control", "no-cache")
        self.send_header("connection", "keep-alive")
        self.end_headers()

        def write(event: str, data: dict):
            self.wfile.write(sse(event, data))
            self.wfile.flush()

        write("response.created", {
            "type": "response.created",
            "response": {
                "id": rid,
                "object": "response",
                "created_at": now_s(),
                "status": "in_progress",
                "model": body.get("model"),
                "output": [],
            },
        })
        write("response.in_progress", {
            "type": "response.in_progress",
            "response": {"id": rid, "status": "in_progress"},
        })

        try:
            with self.provider_request(body, api_key, stream=False) as resp:
                chat = json.loads(resp.read() or b"{}")
            full_response = chat_to_response(body, chat)
            full_response["id"] = rid

            for output_index, item in enumerate(full_response.get("output") or []):
                write("response.output_item.added", {
                    "type": "response.output_item.added",
                    "response_id": rid,
                    "output_index": output_index,
                    "item": item,
                })

                if item.get("type") == "message":
                    for content_index, part in enumerate(item.get("content") or []):
                        text = part.get("text") or ""
                        write("response.content_part.added", {
                            "type": "response.content_part.added",
                            "response_id": rid,
                            "item_id": item.get("id"),
                            "output_index": output_index,
                            "content_index": content_index,
                            "part": {"type": "output_text", "text": "", "annotations": []},
                        })
                        if text:
                            write("response.output_text.delta", {
                                "type": "response.output_text.delta",
                                "response_id": rid,
                                "item_id": item.get("id"),
                                "output_index": output_index,
                                "content_index": content_index,
                                "delta": text,
                            })
                        write("response.output_text.done", {
                            "type": "response.output_text.done",
                            "response_id": rid,
                            "item_id": item.get("id"),
                            "output_index": output_index,
                            "content_index": content_index,
                            "text": text,
                        })
                        write("response.content_part.done", {
                            "type": "response.content_part.done",
                            "response_id": rid,
                            "item_id": item.get("id"),
                            "output_index": output_index,
                            "content_index": content_index,
                            "part": part,
                        })

                write("response.output_item.done", {
                    "type": "response.output_item.done",
                    "response_id": rid,
                    "output_index": output_index,
                    "item": item,
                })

            write("response.completed", {
                "type": "response.completed",
                "response": full_response,
            })
            self.wfile.write(sse_done())
            self.wfile.flush()
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode("utf-8", errors="replace")
            self.log_message("upstream HTTP %s: %s", exc.code, detail[:1000])
            write("response.failed", {
                "type": "response.failed",
                "response": {
                    "id": rid,
                    "status": "failed",
                    "error": {"message": detail, "type": "server_error"},
                },
            })
            self.wfile.write(sse_done())
            self.wfile.flush()
        except Exception as exc:
            self.log_message("stream bridge error: %r", exc)
            write("response.failed", {
                "type": "response.failed",
                "response": {
                    "id": rid,
                    "status": "failed",
                    "error": {"message": str(exc), "type": "server_error"},
                },
            })
            self.wfile.write(sse_done())
            self.wfile.flush()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=18787)
    args = parser.parse_args()

    server = ThreadingHTTPServer((args.host, args.port), Proxy)
    print(f"AgentKey Responses gateway listening on http://{args.host}:{args.port}", file=sys.stderr, flush=True)
    server.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
