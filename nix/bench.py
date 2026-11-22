import json
import sys
import time
import urllib.error
import urllib.request


def benchmark(url, model, prompt):
    payload = {
        "model": model,
        "messages": [{"role": "user", "content": prompt}],
        "stream": True,
        "temperature": 0,
        "max_tokens": 128,
    }
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
    )
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    first_token = None
    timings = {}
    start = time.perf_counter()
    with opener.open(request, timeout=300) as response:
        for line in response:
            if not line.startswith(b"data:"):
                continue
            received = time.perf_counter()
            data = line[5:].strip()
            if data == b"[DONE]":
                break
            event = json.loads(data)
            if "error" in event:
                raise ValueError(event["error"])
            for choice in event.get("choices", []):
                delta = choice.get("delta", {})
                token = delta.get("content") or delta.get("reasoning_content")
                if first_token is None and token:
                    first_token = received - start
            timings = event.get("timings", timings)

    if first_token is None or "predicted_per_second" not in timings:
        raise ValueError("No complete benchmark result from llama.cpp")
    print(f"Time to first token: {first_token:.3f} s")
    print(f"Generation speed:   {timings['predicted_per_second']:.2f} tok/s")
    print(f"Generated tokens:   {timings['predicted_n']}")


if __name__ == "__main__":
    url, model, *words = sys.argv[1:]
    if words[:1] == ["--"]:
        words = words[1:]
    prompt = " ".join(words) or "Explain how a bicycle works in at least 200 words."
    try:
        benchmark(url, model, prompt)
    except urllib.error.HTTPError as error:
        detail = error.read().decode(errors="replace")
        sys.exit(f"Benchmark failed (HTTP {error.code}): {detail}")
    except (OSError, ValueError, KeyError) as error:
        sys.exit(f"Benchmark failed: {error}")
