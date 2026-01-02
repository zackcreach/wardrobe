defmodule WardrobeWeb.PageController do
  use WardrobeWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
