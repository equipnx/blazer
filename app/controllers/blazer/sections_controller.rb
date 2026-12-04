module Blazer
  class SectionsController < BaseController
    before_action :require_sections
    before_action :set_section, only: [:edit, :update, :destroy, :move]

    def index
      @sections = Blazer::Section.ordered.to_a
      @query_counts = Blazer::Query.active.named.group(:section_id).count
      @dashboard_counts = Blazer::Dashboard.column_names.include?("section_id") ? Blazer::Dashboard.group(:section_id).count : {}
    end

    def new
      @section = Blazer::Section.new
    end

    def create
      @section = Blazer::Section.new(section_params)

      if @section.save
        redirect_to sections_path
      else
        render_errors @section
      end
    end

    def edit
    end

    def update
      if @section.update(section_params)
        redirect_to sections_path
      else
        render_errors @section
      end
    end

    def destroy
      @section.destroy
      redirect_to sections_path
    end

    def move
      @section.move(params[:direction])
      redirect_to sections_path
    end

    private

    # routes are always drawn since checking for the table
    # at boot would require a database connection
    def require_sections
      render plain: "Sections not set up. Run rails generate blazer:home", status: :not_found unless Blazer.sections?
    end

    def set_section
      @section = Blazer::Section.find(params[:id])
    end

    def section_params
      params.require(:section).permit(:name)
    end
  end
end
