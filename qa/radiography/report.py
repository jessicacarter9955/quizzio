from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import ImageReader
from PIL import Image
import os
p=Path('qa-output')
files=sorted(p.glob('*.png'))
expected=50
assert files,'Missing real captures'
c=canvas.Canvas(str(p/'RadQuiz-visual-QA.pdf'),pagesize=A4)
w,h=A4
c.setFillColorRGB(.32,.39,.87);c.rect(0,h-125,w,125,fill=1,stroke=0)
c.setFillColorRGB(1,1,1);c.setFont('Helvetica-Bold',28);c.drawString(35,h-50,'Radiology Trivia')
c.setFont('Helvetica',14);c.drawString(35,h-78,'Functional and visual QA')
c.setFillColorRGB(.13,.17,.24);c.setFont('Helvetica-Bold',17);c.drawString(35,h-160,f'{len(files)} / {expected} real UI captures')
c.setFont('Helvetica',11)
for i,line in enumerate(['Global login-style blue gradient on every app screen.','Exam: optional timer, immediate answer feedback.','Competitive: two-player local match, same questions, timed.','Default 60 seconds; minimum 5 seconds per question.','Online matches and explicit cloud backups use isolated Supabase RPC; device E2E pending.','Evidence: Flutter widget renderer; not a physical device.','Commit: '+os.environ.get('GITHUB_SHA','local')[:12]]):
 c.drawString(35,h-195-i*22,line)
c.showPage()
for f in files:
 c.setFillColorRGB(.32,.39,.87);c.rect(0,h-76,w,76,fill=1,stroke=0)
 c.setFillColorRGB(1,1,1);c.setFont('Helvetica-Bold',18);c.drawString(35,h-35,f.stem.replace('-',' ').title())
 c.setFont('Helvetica',9);c.drawString(35,h-55,('Actual Flutter render / test API fixture | ' if (30<=int(f.stem.split('-')[0])<=37 or int(f.stem.split('-')[0]) in (47,48)) else 'Actual Flutter widget render | ')+os.environ.get('GITHUB_SHA','local')[:12])
 im=Image.open(f);scale=min((w-70)/im.width,(h-125)/im.height)
 c.drawImage(ImageReader(im),(w-im.width*scale)/2,25,width=im.width*scale,height=im.height*scale)
 c.showPage()
c.save()
assert len(files)==expected, f'Incomplete capture coverage: {len(files)}/{expected}'


# Client-facing manual, built only from the same captured application screens.
from reportlab.lib.colors import HexColor
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from xml.sax.saxutils import escape

slides=[
('Getting started','Access the app and choose a learning mode.',
 (1,'Welcome','Open Radiology Trivia to begin studying. Individual practice can be used without connecting to an online challenge.'),
 (2,'Choose your mode','Select Review to learn at your own pace, Exam practice for a structured test, or Competitive to play with another student. Your saved quizzes are available from the home screen.')),
('Learn at your own pace','Review mode is designed for studying without time pressure.',
 (3,'Set up a review','Choose a topic and the number of questions you want to practice. Start whenever you are ready.'),
 (4,'Answer a question','Read the question and select one of the available answers. Tap the bookmark icon to keep a question for later.')),
('Understand every answer','Immediate feedback helps students identify what they know and what needs more practice.',
 (5,'Correct answer','The correct option is highlighted in green with a check mark. Read the explanation before continuing to the next question.'),
 (38,'Incorrect answer','An incorrect choice is marked red, while the correct choice is highlighted green. The explanation helps you understand the difference.')),
('Review results and saved questions','Return to important material without having to search the entire question bank.',
 (6,'Review results','At the end of the session, see your score, accuracy and a question-by-question summary. Save any question from the results.'),
 (7,'Saved questions','The user can bookmark questions during practice or from results, then revisit the saved collection at any time.')),
('Target your weak points','Use previous mistakes to decide what to study next.',
 (8,'Incorrect answers','Open the incorrect-answer collection to revisit questions you previously answered incorrectly.'),
 (26,'Targeted review','Start a focused session using questions that need further practice. Choose the session length and work through them again.')),
('Prepare for an exam','Configure a practice test to suit the time available and the subject being studied.',
 (9,'Exam practice setup','Select the questions and choose whether to enable the timer. Untimed practice remains available.'),
 (10,'Set a time limit','When the timer is enabled, choose how long you have to answer each question. The default is 60 seconds.')),
('Exam timing and feedback','Work through exam questions with clear visual feedback.',
 (11,'Adjust the timer','Choose a shorter or longer time limit. Five seconds is the minimum available setting.'),
 (12,'Correct exam answer','After selecting an answer, the correct option is highlighted in green. Continue to the next question when ready.')),
('Complete an exam','Check errors and review performance after the session.',
 (13,'Incorrect exam answer','A wrong selection is shown in red and the correct option in green. The timer stops once the answer is recorded.'),
 (14,'Exam results','See your score, accuracy and answer-by-answer breakdown. Use the results to decide which topics to revisit.')),
('Play competitively','Two students can share one device and compare scores and response times.',
 (15,'Competitive setup','Choose a timed local match or open the online challenge option to play with classmates on separate devices.'),
 (16,'Player one','The first player answers the questions independently. Correct answers are highlighted in green.')),
('Pass the device','A clear handover separates the two players in a local match.',
 (17,'Player handover','When the first player finishes, pass the device to the second player and tap Ready to play.'),
 (18,'Player two','The second player completes the same questions. An incorrect selection is red and the correct answer is green.')),
('Compare competitive results','The result screen makes it easy to compare performance.',
 (19,'Match results','The winner is determined by the number of correct answers, with response time used to break equal scores.'),
 (20,'Competitive progress','Open the leaderboard area to see your personal competitive activity and access the online rankings.')),
('Manage your learning','Your profile and question bank bring learning tools together.',
 (21,'Profile and study history','Review previous study sessions, change your interface language and open statistics or your cloud account.'),
 (22,'Question bank and uploads','Upload an Excel (.xlsx) or JSON question pack directly from your device. Imported questions are added to your personal bank for future study and quiz creation.')),
('Create questions','Expand the question bank with your own radiography material.',
 (23,'Question editor','Enter the question, answer choices, correct answer and an explanation. The app supports two to four options.'),
 (45,'Two-option question','Select two options for a true-or-false style question, or choose three or four options for multiple choice.')),
('Save your own material','Build a question bank and reusable quizzes tailored to your curriculum.',
 (24,'Question added','After saving, the new question becomes available in the bank. Imported and manually created questions can be used in practice.'),
 (41,'My quizzes','Open your saved quizzes, import a JSON quiz or create a new collection using questions already in the bank.')),
('Build a custom quiz','Select exactly the material you want students to study.',
 (46,'Name the quiz','Give the quiz a recognizable title, such as a topic or module name.'),
 (42,'Select questions','Choose individual questions from the bank, then save them together as a reusable quiz.')),
('Practice or share a quiz','A saved collection can support both self-study and competition.',
 (43,'Saved quiz','Open a custom quiz to practice it, share the collection or challenge classmates using those questions.'),
 (44,'Custom quiz review','Work through the selected questions in a self-paced session, with the same feedback and bookmarking tools as the main review mode.')),
('Follow your progress','Learning statistics help you choose the next study session.',
 (25,'Study statistics','Track accuracy, attempts, incorrect answers and the number of questions practiced.'),
 (39,'Memory and spaced repetition','See how questions are distributed across memory stages and identify material that is ready to be reviewed again.')),
('Study difficult questions and connect','Revisit missed material or connect an account to access online features.',
 (40,'Frequently missed questions','Identify the questions with the most incorrect answers and open a targeted review session.'),
 (27,'Online account access','Open the online account area to connect with classmates. Email sign-in is available; social sign-in requires final provider configuration.')),
('Create your student account','A personal account enables online challenges and cloud-backed learning progress.',
 (28,'Email sign-in','Enter your email and password to access your online account.'),
 (29,'Create an account','Register with an email address and password, then complete email confirmation when requested.')),
('Personalize your profile and challenges','Manage your identity and start a multiplayer activity.',
 (50,'Edit profile','Change your display name and choose a profile photo from your device. Your profile is used in challenges and rankings.'),
 (30,'My challenges','Create a new challenge, join an invitation or revisit previous group challenges. The history updates as students participate.')),
('Set up a group challenge','Choose a topic, questions, time limit and participant capacity.',
 (31,'Create a group quiz','Enter a title, select the question count and adjust the timer and maximum participant limit before generating an invitation.'),
 (32,'Challenge overview','See how many invitations are pending, how many students have joined and how many have finished. Open participants or the quiz leaderboard.')),
('Invite classmates','Share a group invitation or create a personal invitation for a specific student.',
 (48,'Group invitation','Share the invitation link with classmates or copy the backup invitation code. Personal invitations can be generated from the same screen.'),
 (33,'Personal invitation','Generate a link for one named classmate and share it. The organizer can track whether the invitation has been accepted.')),
('Join and follow a challenge','Each student can participate from their own account.',
 (34,'Accept an invitation','Review the quiz title, host, question count and time limit, then accept the invitation to join.'),
 (47,'Participants','View joined classmates and their participation status. Completed players have their scores displayed.')),
('Play and compare online','Online group quizzes use server-side scoring and persistent results.',
 (35,'Online quiz question','Answer each question before the timer expires. Online scoring is managed by the backend, without revealing the correct answer to other participants.'),
 (36,'Group ranking','Completed players are ordered by correct answers and then by response time. Rank 1 appears first, with profile photos when provided.')),
('Return to your challenges','Continue a previous activity or compare overall online performance.',
 (37,'Challenge history','Reopen a previous group challenge to view its progress, participants and results.'),
 (49,'Online leaderboard','Compare overall scores from completed online matches and filter by the last 24 hours, seven days or all time.'))
]
assert sorted(x[0] for _,_,*items in slides for x in items)==list(range(1,51))
by_number={int(f.stem.split('-')[0]):f for f in files}
assert len(by_number)==50
manual=canvas.Canvas(str(p/'Radiology-Trivia-User-Guide.pdf'),pagesize=A4)
manual.setTitle('Radiology Trivia | User Guide')
manual.setAuthor('Radiology Trivia')
ink=HexColor('#182C50');muted=HexColor('#4D6380');accent=HexColor('#5264DF');line=HexColor('#DDE5F4')
def para(c,text,x,y,width,size=11,leading=15,color=muted,bold=False):
 style=ParagraphStyle('p',fontName='Helvetica-Bold' if bold else 'Helvetica',fontSize=size,leading=leading,textColor=color,spaceAfter=0)
 obj=Paragraph(escape(text),style)
 _,height=obj.wrap(width,1000);obj.drawOn(c,x,y-height);return y-height
def footer(c,num):
 c.setStrokeColor(line);c.line(36,43,w-36,43);c.setFillColor(muted);c.setFont('Helvetica',9);c.drawString(36,27,'RADIOLOGY TRIVIA  /  USER GUIDE');c.drawRightString(w-36,27,f'{num:02d}')
def image(c,number,x,y,width,height):
 im=Image.open(by_number[number]).convert('RGB');scale=min(width/im.width,height/im.height)
 iw,ih=im.width*scale,im.height*scale
 c.drawImage(ImageReader(im),x+(width-iw)/2,y+(height-ih)/2,iw,ih)
manual.setFillColor(accent);manual.rect(0,h-228,w,228,fill=1,stroke=0)
manual.setFillColor(HexColor('#FFFFFF'));manual.setFont('Helvetica-Bold',13);manual.drawString(36,h-48,'PRODUCT WALKTHROUGH')
manual.setFont('Helvetica-Bold',39);manual.drawString(36,h-107,'Radiology Trivia')
manual.setFont('Helvetica',21);manual.drawString(36,h-143,'Learn, practice and compete.')
manual.setFont('Helvetica',13);manual.drawString(36,h-180,'A practical guide to the mobile application')
para(manual,'This guide walks you through the app as a student or quiz organizer: choose a learning mode, upload your own questions, create quizzes, invite classmates, and track your progress.',36,h-254,w-72,12,17,ink)
image(manual,2,36,240,240,276);image(manual,36,319,240,240,276)
para(manual,'The application is adaptable to your needs. Branding, layout, content, learning modes and scoring can all be refined together. The screens show functional testing with test accounts; final iOS, social sign-in and cross-device validation are part of delivery.',36,214,w-72,11,16)
para(manual,'Question uploads: Excel uses a Questions worksheet with question_id, question, option_a, option_b and correct_option columns; optional columns include option_c, option_d, explanation and category. JSON is also supported.',36,137,w-72,10,14)
footer(manual,1);manual.showPage()
for n,(title,subtitle,*items) in enumerate(slides,2):
 manual.setFillColor(accent);manual.setFont('Helvetica-Bold',10);manual.drawString(36,h-37,f'{n-1:02d} / 25')
 manual.setFillColor(ink);manual.setFont('Helvetica-Bold',25);manual.drawString(36,h-68,title)
 para(manual,subtitle,36,h-82,w-72,11,15)
 manual.setStrokeColor(line);manual.line(36,h-112,w-36,h-112)
 col=(w-84)/2
 for j,(num,label,desc) in enumerate(items):
  x=36+j*(col+12)
  para(manual,label,x,h-130,col,14,17,ink,True)
  image(manual,num,x,192,col,474)
  manual.setFillColor(accent);manual.setFont('Helvetica-Bold',9);manual.drawString(x,177,'HOW IT WORKS')
  end=para(manual,desc,x,165,col,11,15)
  assert end>49,(title,label,end)
 footer(manual,n);manual.showPage()
manual.save()
