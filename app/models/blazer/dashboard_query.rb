module Blazer
  class DashboardQuery < Record
    WIDTHS = ["full", "half", "third"]

    belongs_to :dashboard
    belongs_to :query

    validates :dashboard_id, presence: true
    validates :query_id, presence: true
    validates :width, inclusion: {in: WIDTHS}, allow_nil: true, if: -> { has_attribute?(:width) }

    def chart_width
      width = self[:width] if has_attribute?(:width)
      WIDTHS.include?(width) ? width : "full"
    end
  end
end
