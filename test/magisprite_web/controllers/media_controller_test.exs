defmodule MagispriteWeb.MediaControllerTest do
  use MagispriteWeb.ConnCase, async: true

  import Magisprite.GenerationsFixtures

  alias Magisprite.Generations

  setup :register_and_log_in_user

  test "serves the owner's image", %{conn: conn, user: user} do
    generation = generation_fixture(user)

    conn = get(conn, Generations.image_url(generation))

    assert response(conn, 200) == png_bytes()
    assert response_content_type(conn, :png)
  end

  test "returns 404 for another user's image", %{conn: conn} do
    other = Magisprite.AccountsFixtures.user_fixture()
    generation = generation_fixture(other)

    conn = get(conn, Generations.image_url(generation))

    assert response(conn, 404)
  end

  test "returns 404 for path traversal attempts", %{conn: conn, user: user} do
    conn = get(conn, "/media/user_#{user.id}/../../mix.exs")
    assert response(conn, 404)
  end

  test "requires login" do
    conn = get(build_conn(), "/media/user_1/x/base.png")
    assert redirected_to(conn) == ~p"/users/log_in"
  end
end
