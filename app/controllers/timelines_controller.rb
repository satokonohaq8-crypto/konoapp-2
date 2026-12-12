class TimelinesController < ApplicationController
  before_action :authenticate_user!

  def index
    # フォロー中の「公開アカウント」のユーザーID ＋ 自分自身のID をまとめる
    public_following_ids = current_user.following.public_accounts.pluck(:id)
    target_user_ids = public_following_ids + [current_user.id]

    # 有効なプロジェクトに紐付いている実績ログのみを新しい順に取得（ページネーション適用）
    @tweets = Tweet.joins(:goal)
                   .includes(:user, :goal, :likes)
                   .where(user_id: target_user_ids)
                   .order(created_at: :desc)
                   .page(params[:page]).per(20)
  end
end