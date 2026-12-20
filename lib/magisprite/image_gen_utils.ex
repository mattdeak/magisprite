defmodule Magisprite.ImageGenUtils do
  @moduledoc """
  Text-to-image generation through the Replicate HTTP API.

  Uses `black-forest-labs/flux-schnell` by default, which is fast and cheap
  enough for interactive use. Requires `REPLICATE_API_TOKEN`.

  Requests ask Replicate to hold the connection open until the prediction
  finishes (`Prefer: wait`). If it is still running after that, the
  prediction is polled until it succeeds, fails or times out.
  """

  @default_model "black-forest-labs/flux-schnell"
  @poll_interval_ms 1_000
  @max_polls 60

  def default_model, do: @default_model

  @doc "Runs the model and returns the URL of the first output image."
  @spec generate_image(String.t(), String.t()) :: {:ok, String.t()} | {:error, any()}
  def generate_image(prompt, model \\ @default_model) do
    with {:ok, token} <- api_token(),
         {:ok, prediction} <- create_prediction(token, model, prompt),
         {:ok, prediction} <- await(token, prediction, @max_polls) do
      first_output_url(prediction)
    end
  end

  defp api_token do
    case Application.get_env(:magisprite, __MODULE__, [])[:api_token] do
      token when is_binary(token) and token != "" -> {:ok, token}
      _ -> {:error, :missing_replicate_api_token}
    end
  end

  defp create_prediction(token, model, prompt) do
    token
    |> client()
    |> Req.post(
      url: "/models/#{model}/predictions",
      headers: [prefer: "wait"],
      json: %{input: %{prompt: prompt, output_format: "webp"}}
    )
    |> handle_response()
  end

  defp await(_token, %{"status" => "succeeded"} = prediction, _polls_left), do: {:ok, prediction}

  defp await(_token, %{"status" => status} = prediction, _polls_left)
       when status in ["failed", "canceled"] do
    {:error, {:prediction_failed, status, prediction["error"]}}
  end

  defp await(_token, _prediction, 0), do: {:error, :prediction_timeout}

  defp await(token, %{"urls" => %{"get" => url}}, polls_left) do
    Process.sleep(@poll_interval_ms)

    with {:ok, prediction} <- token |> client() |> Req.get(url: url) |> handle_response() do
      await(token, prediction, polls_left - 1)
    end
  end

  defp first_output_url(%{"output" => [url | _]}) when is_binary(url), do: {:ok, url}
  defp first_output_url(%{"output" => url}) when is_binary(url), do: {:ok, url}
  defp first_output_url(prediction), do: {:error, {:unexpected_output, prediction["output"]}}

  defp handle_response({:ok, %Req.Response{status: status, body: body}}) when status in 200..299,
    do: {:ok, body}

  defp handle_response({:ok, %Req.Response{status: status, body: body}}),
    do: {:error, {:replicate_http_error, status, body}}

  defp handle_response({:error, reason}), do: {:error, reason}

  defp client(token) do
    Req.new(
      base_url: "https://api.replicate.com/v1",
      auth: {:bearer, token},
      receive_timeout: 90_000,
      retry: :transient
    )
    |> Req.merge(Application.get_env(:magisprite, __MODULE__, [])[:req_options] || [])
  end
end
