defmodule Magisprite.GenerationsTest do
  use Magisprite.DataCase, async: true

  import Magisprite.AccountsFixtures
  import Magisprite.GenerationsFixtures

  alias Magisprite.{Generations, Storage}

  setup do
    user = user_fixture()
    %{user: user, generation: generation_fixture(user)}
  end

  describe "ownership" do
    test "get_user_generation/2 only returns the owner's generations", %{
      user: user,
      generation: generation
    } do
      other = user_fixture()

      assert Generations.get_user_generation(user.id, generation.id).id == generation.id
      assert Generations.get_user_generation(other.id, generation.id) == nil
    end

    test "get_user_version/2 only returns the owner's versions", %{
      user: user,
      generation: generation
    } do
      {:ok, version} = Generations.add_image_as_version(%{image_data: png_bytes()}, generation)
      other = user_fixture()

      assert Generations.get_user_version(user.id, version.id).id == version.id
      assert Generations.get_user_version(other.id, version.id) == nil
    end
  end

  describe "add_image_as_version/2" do
    test "numbers versions and stores each file", %{generation: generation} do
      attrs = %{"width" => 128, "height" => 128, "color_count" => 16, image_data: png_bytes()}

      assert {:ok, v1} = Generations.add_image_as_version(attrs, generation)
      assert {:ok, v2} = Generations.add_image_as_version(attrs, generation)

      assert {v1.version_number, v2.version_number} == {1, 2}
      assert v1.width == 128 and v1.color_count == 16

      {:ok, path} = Storage.path(Storage.object_key(v2.directory, v2.filename))
      assert File.read!(path) == png_bytes()
    end
  end

  describe "list_user_generations/2" do
    test "returns newest first with versions in order", %{user: user, generation: older} do
      newer = generation_fixture(user)
      {:ok, _} = Generations.add_image_as_version(%{image_data: png_bytes()}, newer)
      {:ok, _} = Generations.add_image_as_version(%{image_data: png_bytes()}, newer)

      assert [first, second] = Generations.list_user_generations(user.id)
      assert first.id == newer.id and second.id == older.id
      assert Enum.map(first.generation_versions, & &1.version_number) == [1, 2]
    end
  end

  describe "delete_generation/1" do
    test "removes the rows and the files", %{generation: generation} do
      {:ok, _} = Generations.add_image_as_version(%{image_data: png_bytes()}, generation)

      assert {:ok, _} = Generations.delete_generation(generation)
      assert Generations.get_user_generation(generation.user_id, generation.id) == nil

      {:ok, path} = Storage.path(generation.directory)
      refute File.exists?(path)
    end
  end

  describe "generate/2" do
    test "rewrites the prompt, calls the model and stores the image", %{user: user} do
      Req.Test.stub(Magisprite.ImageGenUtils, fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        assert conn.request_path == "/v1/models/black-forest-labs/flux-schnell/predictions"
        assert %{"input" => %{"prompt" => prompt}} = Jason.decode!(body)
        assert prompt =~ "a green slime"

        Req.Test.json(conn, %{
          "status" => "succeeded",
          "output" => ["https://replicate.delivery/abc/out-0.webp"]
        })
      end)

      Req.Test.stub(Magisprite.Storage, fn conn ->
        assert conn.host == "replicate.delivery"
        Plug.Conn.send_resp(conn, 200, png_bytes())
      end)

      assert {:ok, generation} = Generations.generate(user.id, "a green slime")
      assert generation.original_prompt == "a green slime"
      assert generation.filename == "base.webp"
      assert String.starts_with?(generation.directory, "user_#{user.id}/")

      {:ok, path} = Storage.path(Storage.object_key(generation.directory, generation.filename))
      assert File.read!(path) == png_bytes()
    end

    test "polls until a slow prediction finishes", %{user: user} do
      {:ok, calls} = Agent.start_link(fn -> 0 end)

      Req.Test.stub(Magisprite.ImageGenUtils, fn conn ->
        case Agent.get_and_update(calls, &{&1, &1 + 1}) do
          0 ->
            Req.Test.json(conn, %{
              "status" => "processing",
              "urls" => %{"get" => "https://api.replicate.com/v1/predictions/p1"}
            })

          _ ->
            assert conn.request_path == "/v1/predictions/p1"
            Req.Test.json(conn, %{"status" => "succeeded", "output" => "https://x.test/o.png"})
        end
      end)

      Req.Test.stub(Magisprite.Storage, &Plug.Conn.send_resp(&1, 200, png_bytes()))

      assert {:ok, generation} = Generations.generate(user.id, "a slow slime")
      assert generation.filename == "base.png"
    end

    test "returns an error and stores nothing when the model fails", %{user: user} do
      Req.Test.stub(Magisprite.ImageGenUtils, fn conn ->
        Req.Test.json(conn, %{"status" => "failed", "error" => "NSFW content detected"})
      end)

      assert {:error, {:prediction_failed, "failed", "NSFW content detected"}} =
               Generations.generate(user.id, "something")

      assert length(Generations.list_user_generations(user.id)) == 1
    end
  end

  test "image_url/1 points at the media route", %{generation: generation} do
    assert Generations.image_url(generation) ==
             "/media/#{generation.directory}/#{generation.filename}"
  end
end
