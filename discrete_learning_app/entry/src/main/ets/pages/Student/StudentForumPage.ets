import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../../utils/RequestUtil';
import {
  ApiResult,
  ForumPostDetailItem,
  ForumPostItem,
  ForumPostPayload,
  ForumReplyItem,
  ForumReplyPayload
} from '../../models/Types';

@Entry
@Component
struct StudentForumPage {
  private readonly forumPostTypeValues: string[] = ['STUDY', 'HELP', 'EXAM', 'EXPERIENCE'];
  private readonly forumPostTypeLabels: string[] = ['学习交流', '问题求助', '考试讨论', '经验分享'];
  private readonly forumFilterValues: string[] = ['', 'STUDY', 'HELP', 'EXAM', 'EXPERIENCE'];
  private readonly forumFilterLabels: string[] = ['全部', '学习交流', '问题求助', '考试讨论', '经验分享'];
  @State postList: ForumPostItem[] = [];
  @State replyList: ForumReplyItem[] = [];
  @State isLoading: boolean = false;
  @State showCreateForm: boolean = false;
  @State showDetail: boolean = false;
  @State selectedFilterType: string = '';
  @State selectedPostTypeIndex: number = 0;
  @State formTitle: string = '';
  @State formContent: string = '';
  @State detailPostId: string = '';
  @State detailTitle: string = '';
  @State detailPostType: string = 'STUDY';
  @State detailContent: string = '';
  @State detailUserName: string = '';
  @State detailUserAvatarUrl: string = '';
  @State detailCreateTime: string = '';
  @State detailReplyCount: number = 0;
  @State replyContent: string = '';

  async aboutToAppear(): Promise<void> {
    await this.loadPosts();
  }

  async loadPosts(): Promise<void> {
    this.isLoading = true;
    try {
      const requestUrl = this.selectedFilterType.length > 0
        ? `/api/forum/posts?postType=${this.selectedFilterType}`
        : '/api/forum/posts';
      const res = await RequestUtil.get<ApiResult<ForumPostItem[]>>(requestUrl);
      this.postList = res.code === 200 && res.data ? res.data : [];
    } catch (err) {
      console.error('Failed to load forum posts:', JSON.stringify(err));
      this.postList = [];
    } finally {
      this.isLoading = false;
    }
  }

  openCreateForm(): void {
    this.selectedPostTypeIndex = 0;
    this.formTitle = '';
    this.formContent = '';
    this.showDetail = false;
    this.showCreateForm = true;
  }

  closeCreateForm(): void {
    this.showCreateForm = false;
    this.selectedPostTypeIndex = 0;
    this.formTitle = '';
    this.formContent = '';
  }

  async submitPost(): Promise<void> {
    if (this.formTitle.trim().length === 0) {
      promptAction.showToast({ message: '请输入帖子标题' });
      return;
    }
    if (this.formContent.trim().length === 0) {
      promptAction.showToast({ message: '请输入帖子内容' });
      return;
    }
    const payload: ForumPostPayload = {
      title: this.formTitle.trim(),
      postType: this.getSelectedPostTypeValue(),
      content: this.formContent.trim()
    };
    try {
      const res = await RequestUtil.post<ApiResult<Object>>('/api/forum/posts', payload);
      if (res.code !== 200) {
        promptAction.showToast({ message: res.message ? res.message : '发布帖子失败' });
        return;
      }
      promptAction.showToast({ message: '发布帖子成功' });
      this.closeCreateForm();
      await this.loadPosts();
    } catch (err) {
      console.error('Failed to submit forum post:', JSON.stringify(err));
    }
  }

  async openDetail(postId: string): Promise<void> {
    if (postId.length === 0) {
      promptAction.showToast({ message: '帖子主键缺失，请刷新后重试' });
      return;
    }
    try {
      const detailRes = await RequestUtil.get<ApiResult<ForumPostDetailItem>>(`/api/forum/posts/${postId}`);
      if (detailRes.code !== 200 || !detailRes.data) {
        promptAction.showToast({ message: detailRes.message ? detailRes.message : '获取帖子详情失败' });
        return;
      }
      const replyRes = await RequestUtil.get<ApiResult<ForumReplyItem[]>>(`/api/forum/posts/${postId}/replies`);
      if (replyRes.code !== 200) {
        promptAction.showToast({ message: replyRes.message ? replyRes.message : '获取回复列表失败' });
        return;
      }
      this.detailPostId = detailRes.data.postId;
      this.detailTitle = detailRes.data.title;
      this.detailPostType = detailRes.data.postType ? detailRes.data.postType : 'STUDY';
      this.detailContent = detailRes.data.content;
      this.detailUserName = detailRes.data.userName ? detailRes.data.userName : '未知用户';
      this.detailUserAvatarUrl = detailRes.data.userAvatarUrl ? detailRes.data.userAvatarUrl : '';
      this.detailCreateTime = this.formatDateTime(detailRes.data.createTime);
      this.detailReplyCount = detailRes.data.replyCount;
      this.replyList = replyRes.data ? replyRes.data : [];
      this.replyContent = '';
      this.showCreateForm = false;
      this.showDetail = true;
    } catch (err) {
      console.error('Failed to open forum post detail:', JSON.stringify(err));
    }
  }

  closeDetail(): void {
    this.showDetail = false;
    this.detailPostId = '';
    this.detailTitle = '';
    this.detailPostType = 'STUDY';
    this.detailContent = '';
    this.detailUserName = '';
    this.detailUserAvatarUrl = '';
    this.detailCreateTime = '';
    this.detailReplyCount = 0;
    this.replyList = [];
    this.replyContent = '';
  }

  async submitReply(): Promise<void> {
    if (this.detailPostId.length === 0) {
      promptAction.showToast({ message: '帖子主键缺失，请刷新后重试' });
      return;
    }
    if (this.replyContent.trim().length === 0) {
      promptAction.showToast({ message: '请输入回复内容' });
      return;
    }
    const payload: ForumReplyPayload = {
      content: this.replyContent.trim()
    };
    try {
      const res = await RequestUtil.post<ApiResult<Object>>(`/api/forum/posts/${this.detailPostId}/replies`, payload);
      if (res.code !== 200) {
        promptAction.showToast({ message: res.message ? res.message : '提交回复失败' });
        return;
      }
      promptAction.showToast({ message: '提交回复成功' });
      await this.openDetail(this.detailPostId);
      await this.loadPosts();
    } catch (err) {
      console.error('Failed to submit forum reply:', JSON.stringify(err));
    }
  }

  formatDateTime(value: string | undefined): string {
    if (!value) {
      return '暂无';
    }
    return value.replace('T', ' ');
  }

  getDisplayUserName(value: string | undefined): string {
    if (!value || value.trim().length === 0) {
      return '未知用户';
    }
    return value;
  }

  getAvatarText(value: string | undefined): string {
    const displayName = this.getDisplayUserName(value);
    return displayName.substring(0, 1).toUpperCase();
  }

  @Builder UserAvatar(avatarUrl: string, userName: string, size: number) {
    if (avatarUrl.length > 0) {
      Image(avatarUrl)
        .width(size)
        .height(size)
        .borderRadius(size / 2)
        .objectFit(ImageFit.Cover)
    } else {
      Stack({ alignContent: Alignment.Center }) {
        Circle()
          .width(size)
          .height(size)
          .fill('#E0F2FE')
        Text(this.getAvatarText(userName))
          .fontSize(size > 32 ? 15 : 12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0369A1')
      }
    }
  }

  getReplyCountText(count: number): string {
    return `${count} 条回复`;
  }

  getPostTypeOptions(): SelectOption[] {
    let options: SelectOption[] = [];
    for (let i = 0; i < this.forumPostTypeLabels.length; i++) {
      options.push({
        value: this.forumPostTypeLabels[i]
      });
    }
    return options;
  }

  getSelectedPostTypeValue(): string {
    if (this.selectedPostTypeIndex < 0 || this.selectedPostTypeIndex >= this.forumPostTypeValues.length) {
      return 'STUDY';
    }
    return this.forumPostTypeValues[this.selectedPostTypeIndex];
  }

  getSelectedPostTypeLabel(): string {
    return this.getPostTypeLabel(this.getSelectedPostTypeValue());
  }

  getPostTypeLabel(postType: string | undefined): string {
    if (!postType) {
      return '学习交流';
    }
    const normalizedType = postType.trim().toUpperCase();
    for (let i = 0; i < this.forumPostTypeValues.length; i++) {
      if (this.forumPostTypeValues[i] === normalizedType) {
        return this.forumPostTypeLabels[i];
      }
    }
    return '学习交流';
  }

  getPostTypeTextColor(postType: string | undefined): string {
    const normalizedType = postType ? postType.trim().toUpperCase() : 'STUDY';
    if (normalizedType === 'HELP') {
      return '#2563EB';
    }
    if (normalizedType === 'EXAM') {
      return '#D97706';
    }
    if (normalizedType === 'EXPERIENCE') {
      return '#059669';
    }
    return '#7C3AED';
  }

  getPostTypeBgColor(postType: string | undefined): string {
    const normalizedType = postType ? postType.trim().toUpperCase() : 'STUDY';
    if (normalizedType === 'HELP') {
      return '#DBEAFE';
    }
    if (normalizedType === 'EXAM') {
      return '#FEF3C7';
    }
    if (normalizedType === 'EXPERIENCE') {
      return '#D1FAE5';
    }
    return '#F3E8FF';
  }

  getPostTypeSolidColor(postType: string | undefined): string {
    const normalizedType = postType ? postType.trim().toUpperCase() : 'STUDY';
    if (normalizedType === 'HELP') {
      return '#2563EB';
    }
    if (normalizedType === 'EXAM') {
      return '#D97706';
    }
    if (normalizedType === 'EXPERIENCE') {
      return '#059669';
    }
    return '#7C3AED';
  }

  getFilterTextColor(filterType: string): string {
    if (this.isFilterActive(filterType)) {
      return '#FFFFFF';
    }
    if (filterType.length === 0) {
      return '#374151';
    }
    return this.getPostTypeTextColor(filterType);
  }

  getFilterBgColor(filterType: string): string {
    if (this.isFilterActive(filterType)) {
      if (filterType.length === 0) {
        return '#374151';
      }
      return this.getPostTypeSolidColor(filterType);
    }
    return '#FFFFFF';
  }

  getFilterBorderColor(filterType: string): string {
    if (this.isFilterActive(filterType)) {
      return this.getFilterBgColor(filterType);
    }
    if (filterType.length === 0) {
      return '#D1D5DB';
    }
    return this.getPostTypeBgColor(filterType);
  }

  isFilterActive(filterType: string): boolean {
    return this.selectedFilterType === filterType;
  }

  async applyFilter(filterType: string): Promise<void> {
    if (this.selectedFilterType === filterType) {
      return;
    }
    this.selectedFilterType = filterType;
    await this.loadPosts();
  }

  getHeaderTitle(): string {
    if (this.showCreateForm) {
      return '发布帖子';
    }
    if (this.showDetail) {
      return '帖子详情';
    }
    return '论坛交流';
  }

  handleHeaderBack(): void {
    if (this.showDetail) {
      this.closeDetail();
      return;
    }
    if (this.showCreateForm) {
      this.closeCreateForm();
    }
  }

  build() {
    Column() {
      Row() {
        if (this.showCreateForm || this.showDetail) {
          Row() {
            Text('<')
              .fontSize(24)
              .fontWeight(FontWeight.Medium)
              .fontColor('#1F2430')
          }
          .width(88)
          .justifyContent(FlexAlign.Start)
          .onClick(() => {
            this.handleHeaderBack();
          })
        } else {
          Row()
            .width(88)
        }

        if (this.showCreateForm || this.showDetail) {
          Text(this.getHeaderTitle())
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
        } else {
          Row() {
            Image($r('app.media.forum'))
              .width(24)
              .height(24)
              .objectFit(ImageFit.Contain)
              .margin({ right: 10 })

            Text(this.getHeaderTitle())
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333333')
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        }

        if (this.showCreateForm || this.showDetail) {
          Row()
            .width(88)
        } else {
          Row() {
            Button('发布帖子')
              .fontSize(14)
              .height(32)
              .width(88)
              .backgroundColor('#2563EB')
              .fontColor(Color.White)
              .borderRadius(16)
              .onClick(() => {
                this.openCreateForm();
              })
          }
          .width(88)
          .justifyContent(FlexAlign.End)
        }
      }
      .width('100%')
      .padding({ top: 20, bottom: 20, left: 20, right: 20 })
      .backgroundColor(Color.White)
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.05)', offsetX: 0, offsetY: 2 })
      .alignItems(VerticalAlign.Center)

      if (this.showCreateForm) {
        Scroll() {
          Column() {
            Text('分享你的问题或学习心得')
              .fontSize(13)
              .fontColor('#8A93A6')
              .width('100%')
              .margin({ bottom: 16 })

            Text('帖子类型')
              .fontSize(14)
              .fontColor('#333333')
              .width('100%')
              .margin({ bottom: 8 })

            Select(this.getPostTypeOptions())
              .selected(this.selectedPostTypeIndex)
              .value(this.getSelectedPostTypeLabel())
              .font({ size: 15, weight: FontWeight.Regular })
              .fontColor('#666666')
              .width('100%')
              .height(46)
              .backgroundColor('#F5F7FA')
              .borderRadius(10)
              .padding({ left: 6, right: 6 })
              .margin({ bottom: 12 })
              .onSelect((index: number) => {
                this.selectedPostTypeIndex = index;
              })

            TextInput({ text: this.formTitle, placeholder: '请输入帖子标题' })
              .height(46)
              .backgroundColor('#F5F7FA')
              .borderRadius(10)
              .margin({ bottom: 12 })
              .onChange((value: string) => {
                this.formTitle = value;
              })

            TextArea({ text: this.formContent, placeholder: '请输入帖子内容' })
              .height(140)
              .width('100%')
              .backgroundColor('#F5F7FA')
              .borderRadius(10)
              .padding(12)
              .margin({ bottom: 20 })
              .onChange((value: string) => {
                this.formContent = value;
              })

            Row() {
              Button('取消')
                .layoutWeight(1)
                .height(42)
                .backgroundColor('#E0E0E0')
                .fontColor('#333333')
                .margin({ right: 10 })
                .onClick(() => {
                  this.closeCreateForm();
                })

              Button('发布')
                .layoutWeight(1)
                .height(42)
                .backgroundColor('#2563EB')
                .fontColor(Color.White)
                .onClick(async () => {
                  await this.submitPost();
                })
            }
            .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .justifyContent(FlexAlign.Start)
          .padding(18)
          .margin({ top: 8, bottom: 16 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ radius: 10, color: 'rgba(0,0,0,0.04)', offsetX: 0, offsetY: 3 })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 8 })
        .scrollBar(BarState.Off)
        .align(Alignment.TopStart)
      } else if (this.showDetail) {
        Scroll() {
          Column() {
            Column() {
              Row() {
                Text(this.detailTitle)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#333333')
                  .layoutWeight(1)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ right: 12 })

                Text(this.getPostTypeLabel(this.detailPostType))
                  .fontSize(12)
                  .fontColor(this.getPostTypeTextColor(this.detailPostType))
                  .backgroundColor(this.getPostTypeBgColor(this.detailPostType))
                  .borderRadius(10)
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              .margin({ bottom: 12 })

              Row() {
                this.UserAvatar(this.detailUserAvatarUrl, this.detailUserName, 28)
                Blank()
                  .width(8)
                Text(this.getDisplayUserName(this.detailUserName))
                  .fontSize(13)
                  .fontColor('#666666')
                  .layoutWeight(1)

                Text(this.formatDateTime(this.detailCreateTime))
                  .fontSize(12)
                  .fontColor('#999999')
              }
              .width('100%')
              .margin({ bottom: 12 })

              Text(this.detailContent)
                .fontSize(15)
                .fontColor('#333333')
                .lineHeight(23)
                .width('100%')
                .margin({ bottom: 12 })

              Text(this.getReplyCountText(this.detailReplyCount))
                .fontSize(12)
                .fontColor('#64748B')
                .width('100%')
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Color.White)
            .borderRadius(16)
            .shadow({ radius: 8, color: 'rgba(0,0,0,0.03)', offsetX: 0, offsetY: 2 })

            Column() {
              Text('全部回复')
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .width('100%')
                .margin({ bottom: 12 })

              if (this.replyList.length === 0) {
                Text('暂无回复，来发表第一条评论吧')
                  .fontSize(14)
                  .fontColor('#999999')
                  .width('100%')
                  .margin({ bottom: 14 })
              } else {
                Column() {
                  ForEach(this.replyList, (item: ForumReplyItem) => {
                    Column() {
                      Row() {
                        this.UserAvatar(item.userAvatarUrl ? item.userAvatarUrl : '', item.userName ? item.userName : '', 28)
                        Blank()
                          .width(8)
                        Text(this.getDisplayUserName(item.userName))
                          .fontSize(14)
                          .fontWeight(FontWeight.Medium)
                          .fontColor('#333333')
                          .layoutWeight(1)
                        Text(this.formatDateTime(item.createTime))
                          .fontSize(12)
                          .fontColor('#999999')
                      }
                      .width('100%')
                      .margin({ bottom: 6 })

                      Text(item.content)
                        .fontSize(14)
                        .fontColor('#333333')
                        .lineHeight(21)
                        .width('100%')
                    }
                    .width('100%')
                    .padding(12)
                    .margin({ bottom: 8 })
                    .backgroundColor('#F8FAFC')
                    .borderRadius(12)
                  })
                }
                .width('100%')
                .margin({ bottom: 10 })
              }

              TextArea({ text: this.replyContent, placeholder: '写下你的回复...' })
                .height(76)
                .width('100%')
                .backgroundColor('#F5F7FA')
                .borderRadius(10)
                .padding(12)
                .margin({ bottom: 12 })
                .onChange((value: string) => {
                  this.replyContent = value;
                })

              Button('提交回复')
                .width('100%')
                .height(42)
                .backgroundColor('#059669')
                .fontColor(Color.White)
                .borderRadius(12)
                .onClick(async () => {
                  await this.submitReply();
                })
            }
            .width('100%')
            .padding(16)
            .margin({ top: 12 })
            .backgroundColor(Color.White)
            .borderRadius(16)
            .shadow({ radius: 8, color: 'rgba(0,0,0,0.03)', offsetX: 0, offsetY: 2 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .justifyContent(FlexAlign.Start)
          .padding({ top: 8, bottom: 16 })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
        .scrollBar(BarState.Off)
        .align(Alignment.TopStart)
      } else if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color('#2563EB')
          Text('加载中...')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 10 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Column() {
          Scroll() {
            Row({ space: 8 }) {
              ForEach(this.forumFilterValues, (filterType: string, index?: number) => {
                Text(this.forumFilterLabels[index !== undefined ? index : 0])
                  .fontSize(13)
                  .fontColor(this.getFilterTextColor(filterType))
                  .backgroundColor(this.getFilterBgColor(filterType))
                  .borderRadius(16)
                  .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                  .border({
                    width: 1,
                    color: this.getFilterBorderColor(filterType)
                  })
                  .onClick(async () => {
                    await this.applyFilter(filterType);
                  })
              })
            }
          }
          .width('100%')
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .margin({ left: 15, right: 15, top: 12, bottom: 8 })

          if (this.postList.length === 0) {
            Column() {
              Text('当前标签下暂无帖子')
                .fontSize(16)
                .fontColor('#999999')
            }
            .width('100%')
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
          } else {
            Scroll() {
          Column() {
            ForEach(this.postList, (item: ForumPostItem, index?: number) => {
              Column() {
                Row() {
                  Text(item.title)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333333')
                    .layoutWeight(1)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .margin({ right: 12 })

                  Text(this.getPostTypeLabel(item.postType))
                    .fontSize(12)
                    .fontColor(this.getPostTypeTextColor(item.postType))
                    .backgroundColor(this.getPostTypeBgColor(item.postType))
                    .borderRadius(10)
                    .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)
                .margin({ bottom: 10 })

                Row() {
                  this.UserAvatar(item.userAvatarUrl ? item.userAvatarUrl : '', item.userName ? item.userName : '', 28)
                  Blank()
                    .width(8)
                  Text(this.getDisplayUserName(item.userName))
                    .fontSize(13)
                    .fontColor('#666666')
                    .layoutWeight(1)

                  Text(this.formatDateTime(item.createTime))
                    .fontSize(12)
                    .fontColor('#999999')
                }
                .width('100%')
                .margin({ bottom: 8 })

                if (item.contentSummary && item.contentSummary.length > 0) {
                  Text(item.contentSummary)
                    .fontSize(14)
                    .fontColor('#555555')
                    .width('100%')
                    .lineHeight(21)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .margin({ bottom: 8 })
                }

                Text(this.getReplyCountText(item.replyCount))
                  .fontSize(12)
                  .fontColor('#64748B')
                  .width('100%')
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })
              .margin({ top: index ? 10 : 0 })
              .backgroundColor(Color.White)
              .borderRadius(14)
              .shadow({ radius: 8, color: 'rgba(0,0,0,0.03)', offsetX: 0, offsetY: 2 })
              .onClick(async () => {
                await this.openDetail(item.postId);
              })
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .justifyContent(FlexAlign.Start)
          .padding({ top: 8, bottom: 20 })
            }
            .width('100%')
            .layoutWeight(1)
            .padding({ left: 15, right: 15 })
            .scrollBar(BarState.Off)
            .align(Alignment.TopStart)
          }
        }
        .width('100%')
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
