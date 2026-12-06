initialize_settings() {
  local settings="$PI_CODING_AGENT_DIR/settings.json"
  local source="$settings" pending
  [[ -f "$settings" ]] || source=/dev/null
  if jq -e '.codemode.mode != null and .compaction.keepRecentTokens != null' "$source" >/dev/null; then
    return
  fi

  pending=$(mktemp "$settings.XXXXXX")
  if jq -s '
    .[0] // {}
    | .codemode.mode //= "only"
    | .compaction.keepRecentTokens //= 6000
  ' "$source" >"$pending"; then
    mv -f "$pending" "$settings"
  else
    rm -f "$pending"
    die "Could not read $settings."
  fi
}

write_model_config() {
  local config="$PI_CODING_AGENT_DIR/models.json" pending
  pending=$(mktemp "$config.XXXXXX")
  if server_get props | jq -e --arg id "$id" --arg name "$model" --arg baseUrl "$endpoint/v1" '
    .default_generation_settings.n_ctx as $ctx
    | select(($ctx | type) == "number" and $ctx >= 4)
    | {
        providers: {
          local: {
            $baseUrl,
            api: "openai-completions",
            apiKey: "local",
            models: [{
              $id,
              $name,
              contextWindow: $ctx,
              maxTokens: ([4096, ($ctx / 4 | floor)] | min),
              input: (if .modalities.vision then ["text", "image"] else ["text"] end)
            }]
          }
        }
      }
  ' >"$pending"; then
    mv -f "$pending" "$config"
  else
    rm -f "$pending"
    die "Could not read model capabilities from $endpoint/props. Is llama-server ready?"
  fi
}

run_pi() {
  export PI_CODING_AGENT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/local-ai/$1"
  mkdir -p "$PI_CODING_AGENT_DIR"
  initialize_settings
  write_model_config
  pi --model "local/$id" --tools +codemode "${args[@]}"
}
