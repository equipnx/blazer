module Blazer
  class Section < Record
    validates :name, presence: true

    scope :ordered, -> { order(:position, :name, :id) }

    before_create :set_position
    before_destroy :clear_members

    def move(direction)
      sections = self.class.ordered.to_a
      index = sections.index(self)
      target = direction.to_s == "up" ? index - 1 : index + 1
      return false if target < 0 || target >= sections.size

      sections[index], sections[target] = sections[target], sections[index]
      self.class.transaction do
        sections.each_with_index do |section, i|
          section.update!(position: i) if section.position != i
        end
      end
      true
    end

    private

    def set_position
      self.position ||= (self.class.maximum(:position) || -1) + 1
    end

    # not dependent: :nullify
    # since section_id is optional on each table
    def clear_members
      [Blazer::Query, Blazer::Dashboard].each do |model|
        model.where(section_id: id).update_all(section_id: nil) if model.column_names.include?("section_id")
      end
    end
  end
end
