defmodule Magisprite.LlmUtilsTest do
  use ExUnit.Case, async: true

  alias Magisprite.LlmUtils

  test "without an OpenAI key the prompt gets a fixed pixel-art suffix" do
    # The test environment configures no OpenAI key.
    assert {:ok, prompt} = LlmUtils.get_pixelified_prompt("  a green slime ")
    assert prompt == "a green slime, high resolution pixel art sprite, plain background"
  end
end
