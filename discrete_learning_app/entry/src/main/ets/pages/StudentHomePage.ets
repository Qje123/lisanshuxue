import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { AuthUtil } from '../utils/AuthUtil';
import { RequestUtil } from '../utils/RequestUtil';
import { StorageUtil } from '../utils/StorageUtil';
import {
  ApiResult,
  ChapterItem,
  HomeModuleItem,
  MessageContactItem,
  MessageListItem,
  MessageSessionItem,
  StudentAssignmentItem,
  StudentExamRecordItem,
  StudentPaperItem,
  UserInfo,
  UserMeItem
} from '../models/Types';

interface WelcomeBannerItem {
  id: string;
  title: string;
  subtitle: string;
  note: string;
  startColor: string;
  endColor: string;
}

interface ReminderPreviewItem {
  id: string;
  title: string;
  type: string;
  timeText: string;
}

interface ReminderCacheResult {
  initialized: boolean;
  ids: string[];
}

interface ReminderIdItem {
  id: string;
}

@Entry
@Component
struct StudentHomePage {
  @State username: string = '';
  @State realName: string = '';
  @State phone: string = '';
  @State email: string = '';
  @State role: string = 'STUDENT';
  @State className: string = '';
  @State currentTab: number = 0;
  @State isMessageLoading: boolean = false;
  @State sessionList: MessageSessionItem[] = [];
  @State isProfileLoading: boolean = false;
  @State chapterCount: number = 0;
  @State submittedAssignmentCount: number = 0;
  @State examCount: number = 0;
  @State recentScoreText: string = '--';
  @State showReminderDialog: boolean = false;
  @State reminderItems: ReminderPreviewItem[] = [];
  @State newAssignmentCount: number = 0;
  @State newExamCount: number = 0;
  @State totalUnreadCount: number = 0;

  private readonly welcomeBanners: WelcomeBannerItem[] = [
    {
      id: 'welcome-1',
      title: '欢迎来到离散数学课堂',
      subtitle: '从章节学习到考试练习，一站式完成学习闭环',
      note: '今日建议：先看章节，再做练习，最后回顾错题',
      startColor: '#5B8CFF',
      endColor: '#6DD5FA'
    },
    {
      id: 'welcome-2',
      title: '本周学习目标已开启',
      subtitle: '坚持完成章节、作业和论坛互动，稳步提升成绩',
      note: '学习提醒：合理安排时间，优先完成未提交任务',
      startColor: '#7F7FD5',
      endColor: '#86A8E7'
    },
    {
      id: 'welcome-3',
      title: '考试与练习入口已准备好',
      subtitle: '随时进入练习考试页面，检查自己的掌握情况',
      note: '冲刺建议：考前重点复习命题、关系和图论内容',
      startColor: '#36D1DC',
      endColor: '#5B86E5'
    }
  ];

  private readonly moduleList: HomeModuleItem[] = [
    {
      id: 'module-chapter',
      title: '章节学习',
      subtitle: '查看章节内容',
      route: 'pages/Student/StudentChapterPage',
      badge: '章',
      bgColor: '#F6F9FF',
      accentColor: '#4F7CFF',
      icon: $r('app.media.chapter')
    },
    {
      id: 'module-assignment',
      title: '作业中心',
      subtitle: '完成作业任务',
      route: 'pages/Student/StudentAssignmentPage',
      badge: '业',
      bgColor: '#F2FBF7',
      accentColor: '#31B57C',
      icon: $r('app.media.assignment')
    },
    {
      id: 'module-exam',
      title: '在线测试',
      subtitle: '进入测试中心',
      route: 'pages/Student/StudentExamPage',
      badge: '考',
      bgColor: '#F4F8FF',
      accentColor: '#3F8CFF',
      icon: $r('app.media.exam')
    },
    {
      id: 'module-forum',
      title: '论坛交流',
      subtitle: '参与论坛交流',
      route: 'pages/Student/StudentForumPage',
      badge: '论',
      bgColor: '#FFF8EF',
      accentColor: '#FFB547',
      icon: $r('app.media.forum')
    }
  ];

  async aboutToAppear(): Promise<void> {
    await this.loadCachedUser();
    await this.loadProfile();
    await this.loadLearningOverview();
    await this.loadSessions();
  }

  async onPageShow(): Promise<void> {
    if (this.currentTab === 0) {
      await this.loadLearningOverview();
    }
    if (this.currentTab === 1) {
      await this.loadSessions();
    }
    if (this.currentTab === 2) {
      await this.loadProfile();
      await this.loadLearningOverview();
    }
  }

  async loadCachedUser(): Promise<void> {
    const user = await AuthUtil.getUserInfo();
    if (user && user.username) {
      this.username = user.username;
    }
    if (user && user.realName) {
      this.realName = user.realName;
    }
    if (user && user.phone) {
      this.phone = user.phone;
    }
    if (user && user.email) {
      this.email = user.email;
    }
    if (user && user.role) {
      this.role = user.role;
    }
  }

  async loadProfile(): Promise<void> {
    this.isProfileLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<UserMeItem>>('/api/auth/me');
      if (res.code === 200 && res.data) {
        this.username = res.data.username;
        this.realName = res.data.realName ? res.data.realName : '';
        this.phone = res.data.phone ? res.data.phone : '';
        this.email = res.data.email ? res.data.email : '';
        this.role = res.data.role ? res.data.role : 'STUDENT';
        const cacheUser: UserInfo = {
          userId: res.data.userId,
          id: res.data.userId,
          username: res.data.username,
          realName: res.data.realName,
          role: res.data.role,
          phone: res.data.phone,
          email: res.data.email
        };
        await AuthUtil.saveUserInfo(cacheUser);
      }
    } catch (err) {
      console.error('Failed to load user profile:', JSON.stringify(err));
    } finally {
      this.isProfileLoading = false;
    }
  }

  async loadLearningOverview(): Promise<void> {
    try {
      const responses = await Promise.all([
        RequestUtil.get<ApiResult<ChapterItem[]>>('/api/student/chapters'),
        RequestUtil.get<ApiResult<StudentAssignmentItem[]>>('/api/student/assignments'),
        RequestUtil.get<ApiResult<StudentPaperItem[]>>('/api/student/papers'),
        RequestUtil.get<ApiResult<StudentExamRecordItem[]>>('/api/student/exams/records')
      ]);
      const chapterRes = responses[0] as ApiResult<ChapterItem[]>;
      const assignmentRes = responses[1] as ApiResult<StudentAssignmentItem[]>;
      const paperRes = responses[2] as ApiResult<StudentPaperItem[]>;
      const recordRes = responses[3] as ApiResult<StudentExamRecordItem[]>;

      const chapterList: ChapterItem[] = chapterRes.code === 200 && chapterRes.data ? chapterRes.data : [];
      const assignmentList: StudentAssignmentItem[] = assignmentRes.code === 200 && assignmentRes.data ? assignmentRes.data : [];
      const paperList: StudentPaperItem[] = paperRes.code === 200 && paperRes.data ? paperRes.data : [];
      const recordList: StudentExamRecordItem[] = recordRes.code === 200 && recordRes.data ? recordRes.data : [];

      this.chapterCount = chapterList.length;
      this.submittedAssignmentCount = assignmentList.filter((item: StudentAssignmentItem) => item.submitted === true).length;
      this.examCount = recordList.length;
      this.recentScoreText = this.getRecentScoreText(recordList);
      await this.syncLocalReminders(assignmentList, paperList);

      if (assignmentList.length > 0 && assignmentList[0].className && assignmentList[0].className!.length > 0) {
        this.className = assignmentList[0].className!;
      } else if (paperList.length > 0 && paperList[0].className && paperList[0].className!.length > 0) {
        this.className = paperList[0].className!;
      } else {
        this.className = '';
      }
    } catch (err) {
      this.className = '';
      console.error('Failed to load learning overview:', JSON.stringify(err));
    }
  }

  getReminderKey(type: string): string {
    const userKey = this.username.length > 0 ? this.username : 'student';
    return `${type}_${userKey}`;
  }

  async getCachedReminderIds(key: string): Promise<ReminderCacheResult> {
    const rawValue = await StorageUtil.getString(key, '');
    if (rawValue.length === 0) {
      return { initialized: false, ids: [] } as ReminderCacheResult;
    }
    try {
      const parsed = JSON.parse(rawValue) as string[];
      if (!Array.isArray(parsed)) {
        return { initialized: true, ids: [] } as ReminderCacheResult;
      }
      const ids: string[] = [];
      for (let i = 0; i < parsed.length; i++) {
        if (typeof parsed[i] === 'string' && parsed[i].length > 0) {
          ids.push(parsed[i]);
        }
      }
      return { initialized: true, ids: ids } as ReminderCacheResult;
    } catch (_error) {
      return { initialized: true, ids: [] } as ReminderCacheResult;
    }
  }

  async saveReminderIds(key: string, ids: string[]): Promise<void> {
    await StorageUtil.setString(key, JSON.stringify(ids));
  }

  getCurrentIds<T extends ReminderIdItem>(list: T[]): string[] {
    const ids: string[] = [];
    for (let i = 0; i < list.length; i++) {
      if (list[i].id.length > 0) {
        ids.push(list[i].id);
      }
    }
    return ids;
  }

  async syncLocalReminders(assignmentList: StudentAssignmentItem[], paperList: StudentPaperItem[]): Promise<void> {
    const assignmentKey = this.getReminderKey('assignment_notice');
    const paperKey = this.getReminderKey('paper_notice');
    const assignmentCache = await this.getCachedReminderIds(assignmentKey);
    const paperCache = await this.getCachedReminderIds(paperKey);
    const currentAssignmentIds = this.getCurrentIds(assignmentList);
    const currentPaperIds = this.getCurrentIds(paperList);
    const newAssignments: StudentAssignmentItem[] = [];
    const newPapers: StudentPaperItem[] = [];

    if (assignmentCache.initialized) {
      for (let i = 0; i < assignmentList.length; i++) {
        if (!assignmentCache.ids.includes(assignmentList[i].id)) {
          newAssignments.push(assignmentList[i]);
        }
      }
    }

    if (paperCache.initialized) {
      for (let i = 0; i < paperList.length; i++) {
        if (!paperCache.ids.includes(paperList[i].id)) {
          newPapers.push(paperList[i]);
        }
      }
    }

    await this.saveReminderIds(assignmentKey, currentAssignmentIds);
    await this.saveReminderIds(paperKey, currentPaperIds);

    if (newAssignments.length === 0 && newPapers.length === 0) {
      return;
    }

    const reminderItems: ReminderPreviewItem[] = [];
    for (let i = 0; i < newAssignments.length && reminderItems.length < 3; i++) {
      reminderItems.push({
        id: newAssignments[i].id,
        title: newAssignments[i].title,
        type: 'ASSIGNMENT',
        timeText: this.getAssignmentReminderText(newAssignments[i])
      });
    }
    for (let i = 0; i < newPapers.length && reminderItems.length < 3; i++) {
      reminderItems.push({
        id: newPapers[i].id,
        title: newPapers[i].title,
        type: 'EXAM',
        timeText: this.getPaperReminderText(newPapers[i])
      });
    }

    this.newAssignmentCount = newAssignments.length;
    this.newExamCount = newPapers.length;
    this.reminderItems = reminderItems;
    this.showReminderDialog = true;
  }

  getAssignmentReminderText(item: StudentAssignmentItem): string {
    if (item.endTime && item.endTime.length > 0) {
      return `截止：${this.formatDateTime(item.endTime)}`;
    }
    if (item.startTime && item.startTime.length > 0) {
      return `开始：${this.formatDateTime(item.startTime)}`;
    }
    return '请及时查看并完成';
  }

  getPaperReminderText(item: StudentPaperItem): string {
    if (item.startTime && item.startTime.length > 0) {
      return `开始：${this.formatDateTime(item.startTime)}`;
    }
    if (item.endTime && item.endTime.length > 0) {
      return `结束：${this.formatDateTime(item.endTime)}`;
    }
    return '请按时参加测试';
  }

  closeReminderDialog(): void {
    this.showReminderDialog = false;
  }

  hasAssignmentReminder(): boolean {
    return this.newAssignmentCount > 0;
  }

  hasExamReminder(): boolean {
    return this.newExamCount > 0;
  }

  openAssignmentReminder(): void {
    this.showReminderDialog = false;
    this.openModule('pages/Student/StudentAssignmentPage');
  }

  openExamReminder(): void {
    this.showReminderDialog = false;
    this.openModule('pages/Student/StudentExamPage');
  }

  async loadSessions(): Promise<void> {
    this.isMessageLoading = true;
    try {
      const contactsRes = await RequestUtil.get<ApiResult<MessageContactItem[]>>('/api/messages/contacts');
      const inboxRes = await RequestUtil.get<ApiResult<MessageListItem[]>>('/api/messages/inbox');
      const outboxRes = await RequestUtil.get<ApiResult<MessageListItem[]>>('/api/messages/outbox');
      const contacts: MessageContactItem[] = contactsRes.code === 200 && contactsRes.data ? contactsRes.data : [];
      const inbox: MessageListItem[] = inboxRes.code === 200 && inboxRes.data ? inboxRes.data : [];
      const outbox: MessageListItem[] = outboxRes.code === 200 && outboxRes.data ? outboxRes.data : [];
      this.sessionList = this.buildSessions(contacts, inbox, outbox);
      this.updateTotalUnreadCount();
    } catch (err) {
      console.error('Failed to load message sessions:', JSON.stringify(err));
      this.sessionList = [];
      this.totalUnreadCount = 0;
    } finally {
      this.isMessageLoading = false;
    }
  }

  updateTotalUnreadCount(): void {
    let count = 0;
    for (let i = 0; i < this.sessionList.length; i++) {
      count += this.sessionList[i].unreadCount;
    }
    this.totalUnreadCount = count;
  }

  buildSessions(contacts: MessageContactItem[], inbox: MessageListItem[], outbox: MessageListItem[]): MessageSessionItem[] {
    const sessions: MessageSessionItem[] = [];
    for (let i = 0; i < inbox.length; i++) {
      const item = inbox[i];
      const contact = this.findContact(contacts, item.senderId);
      this.upsertSession(
        sessions,
        item.senderId,
        item.senderRealName ? item.senderRealName : '未知用户',
        contact ? contact.role : '',
        item.contentSummary ? item.contentSummary : item.title,
        item.sendTime,
        item.isRead === 1 ? 0 : 1,
        item.id
      );
    }
    for (let i = 0; i < outbox.length; i++) {
      const item = outbox[i];
      const contact = this.findContact(contacts, item.receiverId);
      this.upsertSession(
        sessions,
        item.receiverId,
        item.receiverRealName ? item.receiverRealName : '未知用户',
        contact ? contact.role : '',
        item.contentSummary ? item.contentSummary : item.title,
        item.sendTime,
        0,
        item.id
      );
    }
    sessions.sort((left: MessageSessionItem, right: MessageSessionItem) => {
      return this.toTimestamp(right.lastTime) - this.toTimestamp(left.lastTime);
    });
    return sessions;
  }

  upsertSession(
    sessions: MessageSessionItem[],
    counterpartId: string,
    counterpartName: string,
    counterpartRole: string | undefined,
    lastMessage: string,
    lastTime: string | undefined,
    unreadIncrement: number,
    messageId: string
  ): void {
    let targetIndex: number = -1;
    for (let i = 0; i < sessions.length; i++) {
      if (sessions[i].counterpartId === counterpartId) {
        targetIndex = i;
        break;
      }
    }
    if (targetIndex < 0) {
      sessions.push({
        counterpartId: counterpartId,
        counterpartName: counterpartName,
        counterpartRole: counterpartRole,
        lastMessage: lastMessage,
        lastTime: lastTime,
        unreadCount: unreadIncrement,
        messageIds: [messageId]
      });
      return;
    }
    const target = sessions[targetIndex];
    target.unreadCount = target.unreadCount + unreadIncrement;
    this.appendMessageId(target, messageId);
    if (this.toTimestamp(lastTime) >= this.toTimestamp(target.lastTime)) {
      target.counterpartName = counterpartName;
      target.counterpartRole = counterpartRole;
      target.lastMessage = lastMessage;
      target.lastTime = lastTime;
    }
  }

  appendMessageId(target: MessageSessionItem, messageId: string): void {
    if (!target.messageIds) {
      target.messageIds = [messageId];
      return;
    }
    for (let i = 0; i < target.messageIds.length; i++) {
      if (target.messageIds[i] === messageId) {
        return;
      }
    }
    target.messageIds.push(messageId);
  }

  findContact(contacts: MessageContactItem[], userId: string): MessageContactItem | undefined {
    for (let i = 0; i < contacts.length; i++) {
      if (contacts[i].userId === userId) {
        return contacts[i];
      }
    }
    return undefined;
  }

  toTimestamp(value: string | undefined): number {
    if (!value || value.length === 0) {
      return 0;
    }
    const timestamp = Date.parse(value.replace(' ', 'T'));
    return Number.isNaN(timestamp) ? 0 : timestamp;
  }

  formatDateTime(value: string | undefined): string {
    if (!value) {
      return '暂无';
    }
    const normalized = value.replace('T', ' ');
    if (normalized.length > 16) {
      return normalized.substring(5, 16);
    }
    return normalized;
  }

  getDisplayName(): string {
    if (this.realName.length > 0) {
      return this.realName;
    }
    if (this.username.length > 0) {
      return this.username;
    }
    return '同学';
  }

  getAvatarText(): string {
    return this.getDisplayName().substring(0, 1);
  }

  getMessageAvatarText(name: string | undefined): string {
    if (!name || name.length === 0) {
      return '?';
    }
    return name.substring(0, 1).toUpperCase();
  }

  @Builder MessageSessionDeleteAction(item: MessageSessionItem) {
    Button('删除')
      .width(72)
      .height('100%')
      .backgroundColor('#E35D5D')
      .fontColor(Color.White)
      .fontSize(13)
      .borderRadius(18)
      .onClick(async () => {
        await this.deleteSession(item);
      })
  }

  getRoleText(role: string | undefined): string {
    if (role === 'STUDENT') {
      return '学生';
    }
    if (role === 'TEACHER') {
      return '教师';
    }
    if (role === 'ADMIN') {
      return '管理员';
    }
    return '未知角色';
  }

  getPhoneText(): string {
    return this.phone.length > 0 ? this.phone : '未填写';
  }

  getStudentNoText(): string {
    return this.username.length > 0 ? this.username : '未同步';
  }

  getRecentScoreText(recordList: StudentExamRecordItem[]): string {
    if (recordList.length === 0) {
      return '暂无成绩';
    }
    const sortedList = recordList.slice().sort((left: StudentExamRecordItem, right: StudentExamRecordItem) => {
      return this.toTimestamp(right.submitTime) - this.toTimestamp(left.submitTime);
    });
    const latestScore = sortedList[0].totalScore;
    if (!latestScore || latestScore.length === 0) {
      return '暂无成绩';
    }
    return `${latestScore} 分`;
  }

  openModule(route: string): void {
    router.pushUrl({ url: route });
  }

  openContactPage(): void {
    router.pushUrl({ url: 'pages/MessageContactPage' });
  }

  openChat(item: MessageSessionItem): void {
    item.unreadCount = 0;
    router.pushUrl({
      url: 'pages/MessageChatPage',
      params: {
        counterpartId: item.counterpartId,
        counterpartName: item.counterpartName,
        counterpartRole: item.counterpartRole
      }
    });
  }

  async deleteSession(item: MessageSessionItem): Promise<void> {
    if (!item.messageIds || item.messageIds.length === 0) {
      promptAction.showToast({ message: '当前会话暂无可删除消息' });
      return;
    }
    this.isMessageLoading = true;
    try {
      for (let i = 0; i < item.messageIds.length; i++) {
        const res = await RequestUtil.delete<ApiResult<Object>>(`/api/messages/${item.messageIds[i]}`);
        if (res.code !== 200) {
          promptAction.showToast({ message: res.message ? res.message : '删除会话失败' });
          return;
        }
      }
      promptAction.showToast({ message: '会话已删除' });
      await this.loadSessions();
    } catch (err) {
      console.error('Failed to delete session from home tab:', JSON.stringify(err));
    } finally {
      this.isMessageLoading = false;
    }
  }

  openProfileDetail(): void {
    router.pushUrl({
      url: 'pages/Student/StudentProfilePage',
      params: {
        realName: this.getDisplayName(),
        username: this.getStudentNoText(),
        phone: this.getPhoneText(),
        email: this.email,
        className: this.className,
        role: this.getRoleText(this.role)
      }
    });
  }

  openChangePassword(): void {
    router.pushUrl({
      url: 'pages/Student/StudentChangePasswordPage'
    });
  }

  openAboutSystem(): void {
    router.pushUrl({
      url: 'pages/Student/StudentAboutPage'
    });
  }

  async logout(): Promise<void> {
    await AuthUtil.clearAuth();
    router.replaceUrl({ url: 'pages/LoginPage' });
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        Column() {
          if (this.currentTab === 0) {
            this.HomeTab()
          } else if (this.currentTab === 1) {
            this.MessageTab()
          } else {
            this.ProfileTab()
          }
        }
        .layoutWeight(1)

        Row() {
          this.BottomTabItem('首页', $r('app.media.home'), 0)
          this.BottomTabItem('消息', $r('app.media.message'), 1)
          this.BottomTabItem('我的', $r('app.media.profile'), 2)
        }
        .width('100%')
        .height(84)
        .padding({ left: 12, right: 12, top: 8, bottom: 12 })
        .backgroundColor(Color.White)
        .border({
          width: { top: 1 },
          color: '#EAECEF'
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F7FB')

      if (this.showReminderDialog) {
        this.LocalReminderDialog()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FB')
  }

  @Builder LocalReminderDialog() {
    Column() {
      Blank()
        .width('100%')
        .layoutWeight(1)
        .backgroundColor('rgba(15,23,42,0.20)')

      Column() {
        Row() {
          Column() {
            Text('新任务提醒')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1F2430')
              .width('100%')
              .margin({ bottom: 8 })

            Text(this.getReminderSummaryText())
              .fontSize(14)
              .fontColor('#667085')
              .width('100%')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Text('稍后')
            .fontSize(14)
            .fontColor('#8A93A6')
            .onClick(() => {
              this.closeReminderDialog();
            })
        }
        .width('100%')
        .margin({ bottom: 16 })
        .alignItems(VerticalAlign.Top)

        Column() {
          ForEach(this.reminderItems, (item: ReminderPreviewItem) => {
            Row() {
              Column() {
                Text(item.type === 'ASSIGNMENT' ? '新作业' : '新测试')
                  .fontSize(12)
                  .fontColor(item.type === 'ASSIGNMENT' ? '#2E9B57' : '#4E7CFF')
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .backgroundColor(item.type === 'ASSIGNMENT' ? '#EDF8F1' : '#EEF4FF')
                  .borderRadius(10)
                  .margin({ bottom: 10 })

                Text(item.title)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#1F2430')
                  .width('100%')
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ bottom: 6 })

                Text(item.timeText)
                  .fontSize(13)
                  .fontColor('#8A93A6')
                  .width('100%')
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding(14)
            .margin({ bottom: 12 })
            .backgroundColor('#F8FAFC')
            .borderRadius(16)
          }, (item: ReminderPreviewItem) => item.id)
        }
        .width('100%')

        Row() {
          Button('我知道了')
            .layoutWeight(1)
            .height(42)
            .fontSize(15)
            .backgroundColor('#EEF2F7')
            .fontColor('#445066')
            .borderRadius(14)
            .onClick(() => {
              this.closeReminderDialog();
            })

          if (this.hasAssignmentReminder()) {
            Button('查看作业')
              .layoutWeight(1)
              .height(42)
              .margin({ left: 10 })
              .fontSize(15)
              .backgroundColor('#31B57C')
              .fontColor(Color.White)
              .borderRadius(14)
              .onClick(() => {
                this.openAssignmentReminder();
              })
          }

          if (this.hasExamReminder()) {
            Button('查看测试')
              .layoutWeight(1)
              .height(42)
              .margin({ left: 10 })
              .fontSize(15)
              .backgroundColor('#4E7CFF')
              .fontColor(Color.White)
              .borderRadius(14)
              .onClick(() => {
                this.openExamReminder();
              })
          }
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 18, bottom: 22 })
      .backgroundColor(Color.White)
      .borderRadius({ topLeft: 24, topRight: 24 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.End)
  }

  getReminderSummaryText(): string {
    if (this.newAssignmentCount > 0 && this.newExamCount > 0) {
      return `你有 ${this.newAssignmentCount} 个新作业和 ${this.newExamCount} 个新测试待查看`;
    }
    if (this.newAssignmentCount > 0) {
      return `你有 ${this.newAssignmentCount} 个新作业待查看`;
    }
    if (this.newExamCount > 0) {
      return `你有 ${this.newExamCount} 个新测试待查看`;
    }
    return '请及时查看最新学习任务';
  }

  @Builder HomeTab() {
    Scroll() {
      Column() {
        Swiper() {
          ForEach(this.welcomeBanners, (item: WelcomeBannerItem) => {
            this.WelcomeBanner(item)
          }, (item: WelcomeBannerItem) => item.id)
        }
        .width('100%')
        .height(200)
        .autoPlay(true)
        .interval(3200)
        .indicator(true)
        .margin({ top: 16 })

        Row() {
          Text('常用功能')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1F2430')
            .width('100%')
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 24, bottom: 16 })

        Grid() {
          ForEach(this.moduleList, (item: HomeModuleItem) => {
            GridItem() {
              this.FunctionCard(item)
            }
          }, (item: HomeModuleItem) => item.id)
        }
        .columnsTemplate('1fr 1fr')
        .columnsGap(14)
        .rowsGap(14)
        .padding({ left: 16, right: 16, bottom: 24 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .scrollBar(BarState.Off)
  }

  @Builder MessageTab() {
    Column() {
      Row() {
        Text('私信')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        Blank()
        Button('新聊天')
          .fontSize(14)
          .height(32)
          .padding({ left: 14, right: 14 })
          .backgroundColor('#5C6BC0')
          .fontColor(Color.White)
          .borderRadius(16)
          .onClick(() => {
            this.openContactPage();
          })
      }
      .width('100%')
      .padding({ top: 20, bottom: 20, left: 20, right: 20 })
      .backgroundColor(Color.White)
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.05)', offsetX: 0, offsetY: 2 })
      .alignItems(VerticalAlign.Center)

      if (this.isMessageLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color('#5C6BC0')
          Text('加载中...')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 10 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (this.sessionList.length === 0) {
        Column() {
          Text('暂无私信会话')
            .fontSize(16)
            .fontColor('#999999')
            .margin({ bottom: 12 })
          Button('选择联系人')
            .height(40)
            .backgroundColor('#5C6BC0')
            .fontColor(Color.White)
            .borderRadius(12)
            .onClick(() => {
              this.openContactPage();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List() {
          ForEach(this.sessionList, (item: MessageSessionItem, index?: number) => {
            ListItem() {
              Row() {
                Stack({ alignContent: Alignment.Center }) {
                  Circle()
                    .width(52)
                    .height(52)
                    .fill('#EAF1FF')
                  Text(this.getMessageAvatarText(item.counterpartName))
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#4E7CFF')
                }
                .margin({ right: 14 })

                Column() {
                  Row() {
                    Text(item.counterpartName ? item.counterpartName : '未知用户')
                      .fontSize(17)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333333')
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    if (item.counterpartRole && item.counterpartRole.length > 0) {
                      Text(this.getRoleText(item.counterpartRole))
                        .fontSize(11)
                        .fontColor('#5C6BC0')
                        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                        .backgroundColor('#EEF2FF')
                        .borderRadius(10)
                        .margin({ left: 8 })
                    }
                  }
                  .width('100%')
                  .margin({ bottom: 8 })
                  .alignItems(VerticalAlign.Center)

                  Text(item.lastMessage ? item.lastMessage : '暂无消息')
                    .fontSize(14)
                    .fontColor('#7A8396')
                    .width('100%')
                    .lineHeight(22)
                    .maxLines(1)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Column() {
                  Text(this.formatDateTime(item.lastTime))
                    .fontSize(12)
                    .fontColor('#999999')
                    .margin({ bottom: item.unreadCount > 0 ? 10 : 8 })
                  if (item.unreadCount > 0) {
                    Text(`${item.unreadCount}`)
                      .fontSize(12)
                      .fontColor(Color.White)
                      .backgroundColor('#F4511E')
                      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      .borderRadius(10)
                      .margin({ bottom: 10 })
                  }
                }
                .alignItems(HorizontalAlign.End)
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })
              .margin({ top: index ? 12 : 0 })
              .backgroundColor(Color.White)
              .borderRadius(18)
              .shadow({ radius: 10, color: 'rgba(31,36,48,0.04)', offsetX: 0, offsetY: 3 })
              .onClick(() => {
                this.openChat(item);
              })
            }
            .swipeAction({
              end: this.MessageSessionDeleteAction(item),
              edgeEffect: SwipeEdgeEffect.Spring
            })
          })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 15, right: 15, bottom: 20 })
        .edgeEffect(EdgeEffect.None)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
  }

  @Builder ProfileTab() {
    Scroll() {
      Column() {
        Row() {
          Column() {
            Text(`你好，${this.getDisplayName()}`)
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
              .width('100%')
              .margin({ bottom: 10 })

            Row() {
              Text(this.className.length > 0 ? this.className : '暂未分班')
                .fontSize(13)
                .fontColor(Color.White)
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .backgroundColor('rgba(255,255,255,0.16)')
                .borderRadius(12)
                .margin({ right: 10 })

              Text(this.getRoleText(this.role))
                .fontSize(13)
                .fontColor('#4E7CFF')
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .backgroundColor(Color.White)
                .borderRadius(12)
            }
            .margin({ bottom: 12 })
            .width('100%')

            Text(`学号：${this.getStudentNoText()}`)
              .fontSize(14)
              .fontColor('rgba(255,255,255,0.88)')
              .width('100%')
              .margin({ bottom: 16 })

            Row() {
              Text('离散数学学习中')
                .fontSize(13)
                .fontColor('rgba(255,255,255,0.88)')
                .layoutWeight(1)

              
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 24, bottom: 24 })
        .linearGradient({
          direction: GradientDirection.Right,
          colors: [['#5B8CFF', 0.0], ['#7B61FF', 1.0]]
        })
        .borderRadius(20)
        .shadow({ radius: 14, color: 'rgba(91,140,255,0.20)', offsetX: 0, offsetY: 6 })

        Column() {
          Text('学习概览')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1F2430')
            .width('100%')
            .margin({ bottom: 14 })

          Row() {
            this.OverviewItem('已学章节', `${this.chapterCount}`)
            this.OverviewItem('已交作业', `${this.submittedAssignmentCount}`)
          }
          .width('100%')
          .margin({ bottom: 12 })

          Row() {
            this.OverviewItem('参加考试', `${this.examCount}`)
            this.OverviewItem('最近成绩', this.recentScoreText)
          }
          .width('100%')
        }
        .width('100%')
        .padding(20)
        .margin({ top: 16 })
        .backgroundColor(Color.White)
        .borderRadius(20)

        Column() {
          Text('账号设置')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1F2430')
            .width('100%')
            .margin({ bottom: 8 })

          this.SettingRow('个人资料', '查看账号与班级信息', () => {
            this.openProfileDetail();
          })
          this.SettingRow('修改密码', '进入安全设置页修改登录密码', () => {
            this.openChangePassword();
          })
          this.SettingRow('关于系统', '查看系统说明与当前版本', () => {
            this.openAboutSystem();
          })
        }
        .width('100%')
        .padding(20)
        .margin({ top: 16 })
        .backgroundColor(Color.White)
        .borderRadius(20)

        if (this.isProfileLoading) {
          Text('资料同步中...')
            .fontSize(13)
            .fontColor('#8A93A6')
            .margin({ top: 14 })
        }

        Button('退出登录')
          .width('100%')
          .height(46)
          .margin({ top: 18, bottom: 24 })
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .backgroundColor('#FF6B6B')
          .fontColor(Color.White)
          .borderRadius(16)
          .onClick(() => {
            this.logout();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16 })
      .alignItems(HorizontalAlign.Start)
    }
    .scrollBar(BarState.Off)
  }

  @Builder WelcomeBanner(item: WelcomeBannerItem) {
    Column() {
      Text(item.title)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(Color.White)
        .width('100%')
        .margin({ bottom: 8 })

      Text(item.subtitle)
        .fontSize(14)
        .fontColor('rgba(255,255,255,0.85)')
        .width('100%')
        .lineHeight(20)
        .margin({ bottom: 16 })

      Text(item.note)
        .fontSize(12)
        .fontColor('rgba(255,255,255,0.9)')
        .padding({ left: 14, right: 14, top: 6, bottom: 6 })
        .backgroundColor('rgba(255,255,255,0.2)')
        .borderRadius(12)
    }
    .width('100%')
    .height('100%')
    .padding(24)
    .linearGradient({
      direction: GradientDirection.RightBottom,
      colors: [[item.startColor, 0.0], [item.endColor, 1.0]]
    })
    .borderRadius(24)
    .margin({ left: 16, right: 16 })
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Center)
  }

  @Builder FunctionCard(item: HomeModuleItem) {
    Column() {
      Row() {
        Image(item.icon)
          .width(52)
          .height(52)
          .objectFit(ImageFit.Contain)
      }
      .width(78)
      .height(78)
      .backgroundColor(item.bgColor)
      .borderRadius(39)
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 16 })

      Text(item.title)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#1F2430')
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .width('100%')
    }
    .width('100%')
    .height(140)
    .backgroundColor(Color.White)
    .borderRadius(24)
    .justifyContent(FlexAlign.Center)
    .shadow({ radius: 16, color: 'rgba(31,36,48,0.03)', offsetX: 0, offsetY: 4 })
    .onClick(() => {
      this.openModule(item.route);
    })
  }

  @Builder OverviewItem(label: string, value: string) {
    Column() {
      Text(label)
        .fontSize(13)
        .fontColor('#8A93A6')
        .margin({ bottom: 10 })

      Text(value)
        .fontSize(value.length > 4 ? 18 : 24)
        .fontWeight(FontWeight.Bold)
        .fontColor(value === '暂无成绩' ? '#8A93A6' : '#1F2430')
    }
    .layoutWeight(1)
    .height(96)
    .margin({ right: 6, left: 6 })
    .padding({ left: 16, right: 16, top: 16, bottom: 16 })
    .backgroundColor('#F7F9FC')
    .borderRadius(16)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Center)
  }

  @Builder SettingRow(title: string, description: string, onTap: () => void) {
    Row() {
      Column() {
        Text(title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#1F2430')
          .width('100%')
          .margin({ bottom: 4 })

        Text(description)
          .fontSize(13)
          .fontColor('#8A93A6')
          .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Blank()
      Text('>')
        .fontSize(18)
        .fontColor('#B3B9C6')
    }
    .width('100%')
    .padding({ top: 14, bottom: 14 })
    .border({
      width: { bottom: 1 },
      color: '#EEF1F6'
    })
    .onClick(() => {
      onTap();
    })
  }

  @Builder BottomTabItem(title: string, icon: Resource, index: number) {
    Column() {
      if (index === 1 && this.totalUnreadCount > 0) {
        Badge({
          count: this.totalUnreadCount,
          maxCount: 99,
          style: { color: 0xFFFFFF, fontSize: 10, badgeSize: 16, badgeColor: '#F4511E' }
        }) {
          Image(icon)
            .width(26)
            .height(26)
            .objectFit(ImageFit.Contain)
            .fillColor(this.currentTab === index ? '#1677FF' : '#B0B8C8')
        }
        .margin({ bottom: 4 })
      } else {
        Image(icon)
          .width(26)
          .height(26)
          .objectFit(ImageFit.Contain)
          .margin({ bottom: 4 })
          .fillColor(this.currentTab === index ? '#1677FF' : '#B0B8C8')
      }

      Text(title)
        .fontSize(12)
        .fontColor(this.currentTab === index ? '#1677FF' : '#B0B8C8')
        .fontWeight(this.currentTab === index ? FontWeight.Medium : FontWeight.Regular)
    }
    .width('100%')
    .height(60)
    .backgroundColor(Color.Transparent)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onClick(async () => {
      this.currentTab = index;
      if (index === 0) {
        await this.loadLearningOverview();
      }
      if (index === 1) {
        await this.loadSessions();
      }
      if (index === 2) {
        await this.loadProfile();
      }
    })
    .layoutWeight(1)
  }
}
