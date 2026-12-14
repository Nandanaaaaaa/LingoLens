class SavedWordsController < ApplicationController
  def index
    @saved_words = SavedWord.includes(translation: { detected_object: :lesson }).order(created_at: :desc)
  end

  def create
    translation = Translation.find(params[:translation_id])
    SavedWord.find_or_create_by!(translation: translation)

    lesson = translation.detected_object.lesson
    redirect_to lesson_path(lesson, language: translation.language_code),
                notice: "Saved \"#{translation.translated_text}\" to your vocabulary!"
  end

  def review
    saved_word = SavedWord.find(params[:id])
    saved_word.mark_reviewed!
    redirect_to saved_words_path, notice: "Marked \"#{saved_word.translation.translated_text}\" as reviewed."
  end

  def destroy
    saved_word = SavedWord.find(params[:id])
    word_text = saved_word.translation.translated_text
    saved_word.destroy!
    redirect_back fallback_location: saved_words_path, notice: "Removed \"#{word_text}\" from saved vocabulary."
  end
end
