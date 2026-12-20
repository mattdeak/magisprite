defmodule MagispriteWeb.CreatorLiveTest do
  use MagispriteWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Magisprite.GenerationsFixtures

  setup :register_and_log_in_user

  test "generating a sprite runs in the background and opens the result", %{conn: conn} do
    Req.Test.stub(Magisprite.ImageGenUtils, fn conn ->
      Req.Test.json(conn, %{"status" => "succeeded", "output" => ["https://x.test/o.webp"]})
    end)

    Req.Test.stub(Magisprite.Storage, &Plug.Conn.send_resp(&1, 200, png_bytes()))

    {:ok, view, _html} = live(conn, ~p"/creator")
    Req.Test.allow(Magisprite.ImageGenUtils, self(), view.pid)
    Req.Test.allow(Magisprite.Storage, self(), view.pid)

    html = view |> form("#generate-form", %{"prompt" => "a brave knight"}) |> render_submit()
    assert html =~ "Generating…"

    # start_async runs the generation in a task linked to the LiveView
    {path, _flash} = assert_redirect(view, 2_000)
    assert path =~ ~r"^/creator\?generation_id=\d+$"
  end

  test "an empty prompt shows a validation error", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/creator")

    assert view |> form("#generate-form", %{"prompt" => "  "}) |> render_submit() =~
             "can&#39;t be blank"
  end

  test "another user's generation is not shown", %{conn: conn} do
    other = Magisprite.AccountsFixtures.user_fixture()
    generation = generation_fixture(other)

    {:ok, _view, html} = live(conn, ~p"/creator?generation_id=#{generation.id}")

    assert html =~ "Image not found"
    refute html =~ generation.directory
  end
end
