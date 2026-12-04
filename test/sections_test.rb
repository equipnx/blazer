require_relative "test_helper"

class SectionsTest < ActionDispatch::IntegrationTest
  def setup
    super
    Blazer::Query.delete_all
    Blazer::Dashboard.delete_all
    Blazer::Section.delete_all
  end

  def test_index
    create_section
    get blazer.sections_path
    assert_response :success
    assert_match "Billing", response.body
  end

  def test_new
    get blazer.new_section_path
    assert_response :success
  end

  def test_create
    post blazer.sections_path, params: {section: {name: "Billing"}}
    assert_redirected_to blazer.sections_path
    assert_equal "Billing", Blazer::Section.last.name
  end

  def test_create_error
    post blazer.sections_path, params: {section: {name: ""}}
    assert_response :unprocessable_entity
  end

  def test_update
    section = create_section
    patch blazer.section_path(section), params: {section: {name: "Finance"}}
    assert_redirected_to blazer.sections_path
    assert_equal "Finance", section.reload.name
  end

  def test_destroy_uncategorizes_members
    section = create_section
    query = create_query(section: section)
    dashboard = Blazer::Dashboard.create!(name: "Test", section: section)

    delete blazer.section_path(section)
    assert_redirected_to blazer.sections_path
    assert_nil query.reload.section_id
    assert_nil dashboard.reload.section_id
  end

  def test_move
    first = create_section(name: "First")
    second = create_section(name: "Second")
    third = create_section(name: "Third")

    post blazer.move_section_path(third, direction: "up")
    assert_equal [first, third, second], Blazer::Section.ordered.to_a

    post blazer.move_section_path(first, direction: "down")
    assert_equal [third, first, second], Blazer::Section.ordered.to_a

    post blazer.move_section_path(third, direction: "up")
    assert_equal [third, first, second], Blazer::Section.ordered.to_a
  end

  def test_query_section
    section = create_section
    post blazer.queries_path, params: {query: {name: "Test", statement: "SELECT 1", data_source: "main", section_id: section.id}}
    assert_equal section, Blazer::Query.last.section
  end

  def test_home_sections
    section = create_section
    create_query(section: section)
    Blazer::Dashboard.create!(name: "Revenue", section: section)

    get blazer.root_path
    assert_response :success
    assert_match %{const sections = [{"id":#{section.id},"name":"Billing"}]}, response.body
    assert_equal 2, response.body.scan(%{"section_id":#{section.id}}).size
    assert_match "Sections", response.body
  end

  def test_home_filter_not_grouped
    create_section
    get blazer.root_path(filter: "mine")
    assert_response :success
    assert_match "const grouped = false", response.body
  end

  def test_not_set_up
    stub_method(Blazer, :sections?, false) do
      create_query

      get blazer.root_path
      assert_response :success
      assert_match "const sections = []", response.body

      get blazer.edit_query_path(Blazer::Query.last)
      assert_response :success
      refute_match "query_section_id", response.body

      get blazer.sections_path
      assert_response :not_found
    end
  end

  private

  def create_section(name: "Billing")
    Blazer::Section.create!(name: name)
  end
end
