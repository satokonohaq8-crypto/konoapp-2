class TweetsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_goal
  before_action :set_tweet, only: [:edit, :update, :destroy]

  # 実績の追加
  def create
    @tweet = @goal.tweets.build(tweet_params)
    @tweet.user = current_user

    if @tweet.save
      redirect_back fallback_location: goal_path(@goal), notice: "実績を記録しました！"
    else
      error_msg = @tweet.errors.full_messages.presence&.join("、") || "実績の記録に失敗しました。"
      redirect_back fallback_location: goal_path(@goal), alert: error_msg
    end
  end

  # 実績の編集画面
  def edit
    @return_to = params[:return_to].presence || request.referer
  end

  # 実績の更新
  def update
    @return_to = params[:return_to].presence
    if @tweet.update(tweet_params)
      redirect_to safe_return_path(@return_to), notice: "実績を更新しました！"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # 実績の削除
  def destroy
    @tweet.destroy
    redirect_back fallback_location: goal_path(@goal), notice: "実績を削除しました。", status: :see_other
  end

  private

  def set_goal
    @goal = current_user.goals.find_by(id: params[:goal_id])
    redirect_to goals_path, alert: "対象のプロジェクトが見つかりません。" if @goal.nil?
  end

  def set_tweet
    @tweet = @goal.tweets.find_by(id: params[:id])
    redirect_to goal_path(@goal), alert: "対象の実績が見つかりません。" if @tweet.nil?
  end

  def tweet_params
    params.require(:tweet).permit(:body, :date, :goal, :todo, :time, :image, :remove_image)
  end

  def safe_return_path(url)
    return goal_path(@goal) if url.blank?

    uri = URI.parse(url)
    if uri.host.nil? && uri.path.start_with?("/") && !uri.path.start_with?("//")
      [uri.path, uri.query].compact.join("?")
    elsif uri.host == request.host
      [uri.path, uri.query].compact.join("?")
    else
      goal_path(@goal)
    end
  rescue URI::InvalidURIError
    goal_path(@goal)
  end
end