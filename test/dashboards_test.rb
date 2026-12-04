require_relative "test_helper"

class DashboardsTest < ActionDispatch::IntegrationTest
  def setup
    super
    Blazer::Query.delete_all
    Blazer::Dashboard.delete_all
  end

  def test_new
    get blazer.new_dashboard_path
    assert_response :success
  end

  def test_create
    post blazer.dashboards_path(params: {dashboard: {name: "Test"}})
    dashboard = Blazer::Dashboard.last
    assert_redirected_to blazer.dashboard_path(dashboard)
    assert_equal "Test", dashboard.name
  end

  def test_show
    dashboard = create_dashboard
    get blazer.dashboard_path(dashboard)
    assert_response :success
  end

  def test_edit
    dashboard = create_dashboard
    get blazer.edit_dashboard_path(dashboard)
    assert_response :success
  end

  def test_update
    dashboard = create_dashboard
    patch blazer.dashboard_path(dashboard, params: {dashboard: {name: "Updated"}})
    dashboard.reload
    assert_redirected_to blazer.dashboard_path(dashboard)
    assert_equal "Updated", dashboard.name
  end

  def test_destroy
    dashboard = create_dashboard
    delete blazer.dashboard_path(dashboard)
    assert_redirected_to blazer.root_path

    assert_raises(ActiveRecord::RecordNotFound) do
      dashboard.reload
    end
  end

  def test_refresh
    dashboard = create_dashboard
    dashboard.queries << create_query
    post blazer.refresh_dashboard_path(dashboard)
    assert_redirected_to blazer.dashboard_path(dashboard)
  end

  def test_widths
    dashboard = create_dashboard
    half = create_query(name: "Half")
    default = create_query(name: "Default")
    invalid = create_query(name: "Invalid")

    patch blazer.dashboard_path(dashboard), params: {
      dashboard: {name: "Test"},
      query_ids: [half.id, default.id, invalid.id],
      widths: {half.id => "half", invalid.id => "enormous"}
    }
    assert_redirected_to blazer.dashboard_path(dashboard)
    assert_equal ["half", "full", "full"], dashboard.dashboard_queries.order(:position).map(&:chart_width)

    get blazer.dashboard_path(dashboard)
    assert_response :success
    assert_match "chart-container chart-half", response.body

    get blazer.edit_dashboard_path(dashboard)
    assert_response :success
    assert_match %{"width":"half"}, response.body
  end

  def test_widths_kept_without_param
    dashboard = create_dashboard
    query = create_query
    dashboard.dashboard_queries.create!(query: query, position: 0, width: "third")

    patch blazer.dashboard_path(dashboard), params: {dashboard: {name: "Test"}, query_ids: [query.id]}
    assert_equal "third", dashboard.dashboard_queries.first.width
  end

  def test_home
    dashboard = create_dashboard
    dashboard.dashboard_queries.create!(query: create_query(name: "Signups", statement: "SELECT 123"), position: 0, width: "third")

    get blazer.root_path
    assert_response :success
    refute_match "home-dashboard", response.body

    patch blazer.dashboard_path(dashboard), params: {dashboard: {home: "1"}}
    get blazer.root_path
    assert_response :success
    assert_match %{id="home-dashboard"}, response.body
    assert_match "chart-container chart-third", response.body
    assert_match "SELECT 123", response.body

    get blazer.root_path(filter: "mine")
    refute_match "home-dashboard", response.body
  end

  def test_home_only_one
    first = create_dashboard
    first.update!(home: true)
    second = create_dashboard

    patch blazer.dashboard_path(second), params: {dashboard: {home: "1"}}
    assert second.reload.home
    refute first.reload.home
  end

  def test_home_not_set_up
    dashboard = create_dashboard
    dashboard.update!(home: true)
    dashboard.dashboard_queries.create!(query: create_query, position: 0)

    stub_method(Blazer, :home_dashboard?, false) do
      get blazer.root_path
      assert_response :success
      refute_match "home-dashboard", response.body

      get blazer.edit_dashboard_path(dashboard)
      assert_response :success
      refute_match "dashboard_home", response.body
    end
  end

  def test_big_number
    run_query "SELECT 123", only_chart: true
    assert_match %{<p class="big-number">123</p>}, response.body
  end

  private

  def create_dashboard
    Blazer::Dashboard.create!(name: "Test")
  end
end
