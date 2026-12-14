class LessonsController < ApplicationController
  def new
    @lesson = Lesson.new
  end

  def create
    @lesson = Lesson.new(lesson_params)

    if @lesson.save
      ProcessLessonJob.perform_later(@lesson.id, custom_classes: parsed_custom_classes.presence)
      redirect_to lesson_path(@lesson), notice: "Image uploaded! Detecting objects..."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @lesson = Lesson.includes(detected_objects: { translations: :saved_word }).find(params[:id])
    @active_language = requested_language || @lesson.target_language
  end

  def destroy
    @lesson = Lesson.find(params[:id])
    lesson_id = @lesson.id
    @lesson.destroy!

    redirect_to root_path, notice: "Lesson ##{lesson_id} was deleted.", status: :see_other
  end

  def translate
    @lesson = Lesson.includes(detected_objects: :translations).find(params[:id])
    language = params[:target_language].to_s

    unless Lesson::SUPPORTED_LANGUAGES.key?(language)
      redirect_to lesson_path(@lesson), alert: "Unsupported target language."
      return
    end

    Lessons::LanguageTranslator.new(@lesson).translate_to(language)
    redirect_to lesson_path(@lesson, language: language)
  rescue MlService::Error => e
    redirect_to lesson_path(@lesson), alert: "Translation failed: #{e.message}"
  end

  private

  def lesson_params
    params.require(:lesson).permit(:target_language, :image)
  end

  def parsed_custom_classes
    raw = params.dig(:lesson, :custom_classes).to_s
    raw.split(",").map(&:strip).reject(&:blank?)
  end

  def requested_language
    code = params[:language].to_s
    code if Lesson::SUPPORTED_LANGUAGES.key?(code)
  end
end
