defmodule Magisprite.LlmUtils do
  @moduledoc """
  Rewrites user prompts so the image model produces usable pixel art.

  When `OPENAI_API_KEY` is set, a small chat model rewrites the prompt
  (adding style hints, removing backgrounds unless asked for, and so on).
  Without a key, a fixed pixel-art suffix is appended instead, so the app
  works with only a Replicate token.
  """

  @default_model "gpt-4o-mini"
  @system_prompt """
  You are a controller of a pixel art system. Your job is to modify a user's query to ensure that it
  can be provided to an image generator to create pixel art. If the user does not ask for scenery, assume they want no background.
  If the user does not specify a particular style of pixel art, assume they want high resolution pixel art.

  Structure your output like this:
      THOUGHTS: Your thoughts on the query and how it should change.
      QUERY: The modified query that you will provide to the image generator.
  """

  @doc "Transforms a prompt into one that emphasises pixel-art generation."
  @spec get_pixelified_prompt(String.t(), String.t()) :: {:ok, String.t()} | {:error, any()}
  def get_pixelified_prompt(prompt, model \\ @default_model) do
    case api_key() do
      nil -> {:ok, fallback_prompt(prompt)}
      key -> rewrite_with_llm(key, prompt, model)
    end
  end

  @doc false
  def fallback_prompt(prompt) do
    "#{String.trim(prompt)}, high resolution pixel art sprite, plain background"
  end

  defp api_key do
    case Application.get_env(:magisprite, __MODULE__, [])[:api_key] do
      key when is_binary(key) and key != "" -> key
      _ -> nil
    end
  end

  defp rewrite_with_llm(key, prompt, model) do
    Req.new(
      base_url: "https://api.openai.com/v1",
      auth: {:bearer, key},
      receive_timeout: 30_000,
      retry: :transient
    )
    |> Req.merge(Application.get_env(:magisprite, __MODULE__, [])[:req_options] || [])
    |> Req.post(
      url: "/chat/completions",
      json: %{
        model: model,
        messages: [
          %{role: "system", content: @system_prompt},
          %{role: "user", content: prompt}
        ]
      }
    )
    |> case do
      {:ok, %Req.Response{status: 200, body: %{"choices" => [choice | _]}}} ->
        {:ok, parse_output(choice["message"]["content"])}

      {:ok, %Req.Response{status: status, body: body}} ->
        {:error, {:openai_http_error, status, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp parse_output(content) do
    content |> String.split("QUERY:") |> List.last() |> String.trim()
  end
end
