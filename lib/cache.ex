defmodule TwMerge.Cache do
  @moduledoc """
  Owns the ETS table that holds the results of `TwMerge.merge/1`. Start it
  before anything calls that function.
  """
  use GenServer

  @default_table_name :tw_merge_cache

  @doc false
  def default_table_name, do: @default_table_name

  def start_link(default) when is_list(default) do
    GenServer.start_link(__MODULE__, default)
  end

  @impl true
  def init(opts \\ []) do
    opts |> Keyword.get(:cache_table_name, @default_table_name) |> create_table()
    TwMerge.Config.default()

    {:ok, []}
  end

  def create_table(table_name \\ @default_table_name) do
    :ets.new(table_name, [:set, :public, :named_table, read_concurrency: true])
  end

  def insert(key, value, table_name \\ @default_table_name) do
    :ets.insert(table_name, {key, value})
  end

  def retrieve(key, table_name \\ @default_table_name) do
    case :ets.lookup(table_name, key) do
      [{^key, value}] -> value
      [] -> nil
    end
  end

  def purge(table_name \\ @default_table_name) do
    :ets.delete_all_objects(table_name)
  end
end
