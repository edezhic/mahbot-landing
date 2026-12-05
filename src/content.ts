export const LANGS = ["en", "ru", "es"] as const;
export type Lang = (typeof LANGS)[number];

/** The page's only conversion point: the exact commands from the product README. */
export const UNIX_INSTALL =
  "curl -fsSL https://raw.githubusercontent.com/edezhic/mahbot/main/install.sh | sh";
export const WINDOWS_INSTALL =
  "irm https://raw.githubusercontent.com/edezhic/mahbot/main/install.ps1 | iex";
/** The product's repository: the page's way in, and the releases the page's version comes from. */
export const REPOSITORY_SLUG = "edezhic/mahbot";
export const REPOSITORY = `https://github.com/${REPOSITORY_SLUG}`;

/** The four capabilities, one page each, at the same Latin slug in every language. */
export const PAGES = ["automations", "software", "documents", "media"] as const;
export type Page = (typeof PAGES)[number];

/** A capability card: its body, and the link at its foot that leads to its page. */
export type Block = { title: string; body: string; page: Page; more: string; moreLabel: string };

/** A worked example: a short heading and what it produces. */
type Example = { title: string; text: string };

/** One exchange: what the visitor typed, what came back, and a line on how it was done. */
export type Exchange = { request: string; answer: string; how: string };

type PageCopy = {
  /** The tab title and the preview title: longer than the heading. */
  title: string;
  description: string;
  /** The page's one top-level heading. */
  heading: string;
  intro: string;
  /** The request → result block, between the introduction and the worked examples. */
  exchanges: { title: string; items: Exchange[] };
  examples: Example[];
  integrations?: { title: string; text: string };
  /** The longer scenarios under the simple examples, with the block's own heading. */
  hardCases: { title: string; items: Example[] };
};

export type Copy = {
  locale: string;
  languageName: string;
  title: string;
  description: string;
  skip: string;
  languagesLabel: string;
  /** Who is speaking in an exchange: announced by a screen reader, never shown. */
  youLabel: string;
  botLabel: string;
  /** The label before the line on how an answer was produced. */
  howLabel: string;
  eyebrow: string;
  tagline: string;
  lede: string;
  cta: string;
  whatTitle: string;
  what: string[];
  doesTitle: string;
  does: Block[];
  back: string;
  pages: Record<Page, PageCopy>;
  getTitle: string;
  getLede: string;
  /** The "how it works" section: its heading and the two paragraphs, one under each drawing. */
  howTitle: string;
  how: [string, string];
  unixLabel: string;
  winLabel: string;
  /** The copy control's words, never shown: its accessible name's prefix and what it announces. */
  copyLabel: string;
  copyDone: string;
  copyError: string;
  /** The repository mark's accessible name: the mark itself says nothing to a screen reader. */
  repositoryLabel: string;
  /** The version's accessible name: the visible text is the version alone, which says little. */
  releaseLabel: (version: string) => string;
};

export const content: Record<Lang, Copy> = {
  en: {
    locale: "en_US",
    languageName: "English",
    title: "MahBot — your own team of digital workers",
    description:
      "An open-source agentic system that runs on your own computer: automations, software, documents and media. Installed with one command.",
    skip: "Skip to content",
    languagesLabel: "Language",
    youLabel: "You",
    botLabel: "MahBot",
    howLabel: "How",
    eyebrow: "Open. Free.",
    tagline: "Your own agents",
    lede: "Scalable team of digital workers for all your needs",
    cta: "Get started",
    whatTitle: "What it is",
    what: [
      "MahBot is a free, open-source agentic system that runs on your own computer. One command installs it as a single program, with no configuration files to write by hand.",
      "Its intelligence comes from a model provider you supply: OpenRouter by default, or any OpenAI-compatible endpoint for chat. MahBot is the system around the model, not the model itself.",
      "You work with it through a desktop app, your own Telegram bot and voice (off by default). The three share one state, so a task started in one carries on in another.",
    ],
    doesTitle: "What it does",
    does: [
      {
        title: "Automations",
        body: "The routine work gets done without you: the inbox worked through and answered, the weekly reports written and sent, a project kept moving while you are elsewhere — it takes the job and brings you the finished result, not a reminder to do it. And what it has no connection for, it builds itself — a small tool for the service you already use, written on request.",
        page: "automations",
        more: "Learn more",
        moreLabel: "Learn more about automations",
      },
      {
        title: "Software",
        body: "Give it a job and it runs a development pipeline: the work is broken into tickets, handed to specialised agents, and every result is checked by reviewers and a tester before it counts as done. It keeps going on its own — what comes back is finished work, not a progress report.",
        page: "software",
        more: "Learn more",
        moreLabel: "Learn more about software",
      },
      {
        title: "Documents",
        body: "Contracts, invoices, reports, presentations, spreadsheets, forms: read a file, fill in your own template, edit an existing one, produce a finished document. Word, Excel, PowerPoint and PDF.",
        page: "documents",
        more: "Learn more",
        moreLabel: "Learn more about documents",
      },
      {
        title: "Media",
        body: "Retouch a photo, build a creative from a brief, lay out a page, cut and assemble a clip — images and video are made and edited for you.",
        page: "media",
        more: "Learn more",
        moreLabel: "Learn more about media",
      },
    ],
    back: "Back to the overview",
    pages: {
      automations: {
        title: "MahBot — automations",
        description:
          "Routine work on a schedule: reports, documents, monitoring and the connections to the services you already use.",
        heading: "Automations",
        intro:
          "Describe the task once and say when it should happen. From then on MahBot does it on its own and brings you the result — not a reminder to do it yourself.",
        exchanges: {
          title: "What you ask, what you get",
          items: [
            {
              request: "Every weekday by nine I want my inbox already sorted: what matters, what I can skip, what I have already answered. Drafts for the routine replies too.",
              answer: "By nine: forty to sixty letters sorted into three lists, eight routine replies already sent on the rule you set, four letters marked as needing your decision.",
              how: "On schedule, the agent connects to your mailbox through a tool it wrote itself for your provider, sorts the mail and prepares the drafts; sending follows the rule you agreed with it.",
            },
            {
              request: "On the first of every month, collect the invoices from the folder, check them against the bank statement, and put the differences in their own file. And make sure no invoice goes missing.",
              answer: "March: thirty-four invoices, thirty-two matched, two out by 1,200 and 340. One invoice was never a file — it was found as a scan in the mail and attached.",
              how: "Once a month the agent reads the folder and the statement, matches the amounts, and hunts for what is missing in the mail; differences are listed, not smoothed over.",
            },
            {
              request: "Watch three competitors — their prices, new products, job ads. A short weekly note on what changed. If something serious happens, tell me straight away.",
              answer: "Monday, nine: half a page of changes. On Thursday it wrote separately: the second competitor has put up a new price list, lower than yours.",
              how: "Once a week the agent goes through the sites, compares them with last week and sends only what actually changed; something serious goes out on its own, at once.",
            },
          ],
        },
        examples: [
          {
            title: "The weekly report.",
            text: "Every week it takes the numbers from your spreadsheet, writes the report in the format you use and puts it where you need it.",
          },
          {
            title: "The watch that never blinks.",
            text: "A competitor's price, a booking that opens, a page that should change: it checks on schedule and speaks up only when something really is different.",
          },
          {
            title: "The paperwork that comes back every month.",
            text: "Invoices, applications, standard letters — your template filled with the new data and the finished document ready to sign.",
          },
          {
            title: "The morning digest.",
            text: "What is new in your field, in your market, in your inbox: read before you sit down and given to you as the short version.",
          },
          {
            title: "The deadlines.",
            text: "The papers for a deadline are prepared in advance, and you hear about it only if something needs your decision.",
          },
        ],
        integrations: {
          title: "Integrations",
          text: "Most of this work happens in other people's systems — mail, a CRM, an internal tool, a site that has no API at all. MahBot does not wait for a plugin: ask, and it writes the connection itself, either as a small tool that talks to the service or by driving the browser you are already signed into. If it can be done through an API or by hand in a browser, it can be done on a schedule.",
        },
        hardCases: {
          title: "The hard cases",
          items: [
            {
              title: "The whole office, not one task.",
              text: "A dozen small automations running together: the inbox sorted before you sit down, last week's promises prepared, the month's invoices assembled, the weekly report written, the papers for a deadline ready a week early. Each is small. Together they are most of the administrative work of a working week.",
            },
            {
              title: "The close of the month.",
              text: "Invoices arrive as PDFs and as photographs, the bank statement as a file. They get matched, the ones without an invoice get flagged, the summary your accountant asks for gets produced, and the whole month ends up in a folder with a name that says what it is. Once a month, whether or not anyone remembers.",
            },
            {
              title: "A new client arrives.",
              text: "A signed contract arrives in the folder it watches. The folder is created, the contract filed, the welcome letter written from your template, the kick-off put in the diary, the first invoice prepared for the date the contract names. The same steps in the same order every time, and the one step that needs a person is the one that asks for you.",
            },
          ],
        },
      },
      software: {
        title: "MahBot — software",
        description:
          "A development pipeline in your own folder: tickets, specialised agents, reviewers and a tester — finished work comes back, not a progress report.",
        heading: "Software",
        intro:
          "Hand it a job the way you would hand it to a team — a website, a script that saves an hour a week, a fix in something that already exists. It breaks the work into tickets, gives them to specialised agents, and every result is checked before it counts as done.",
        exchanges: {
          title: "What you ask, what you get",
          items: [
            {
              request: "Run development on five projects at the same time: shop-api, billing, admin, mobile-backend and internal-tools. I will drop tasks on the board. I want results, not reports.",
              answer: "Five repositories, each with its own board and its own pipeline. In a week: twenty-three tickets closed, five in progress. Every one with a commit and a record of who checked what.",
              how: "Five working folders, each with its own pipeline: analysis, plan, development, review, tests. The tickets do not queue behind each other.",
            },
            {
              request: "The client wants a button in their account that exports all their orders to Excel. Build it and ship it.",
              answer: "An Export button in the account, the file assembled from the database, twelve thousand orders out in three seconds. Tests for an empty list and for a hundred thousand rows. Committed and pushed to your repository.",
              how: "An analyst reads the request, an engineer writes the code and the tests, reviewers and a tester check it, your project's own checks run at the end.",
            },
            {
              request: "We have four hundred files to migrate off the old CRM. Move them to the new one, lose nothing, and show me that nothing was lost.",
              answer: "The migration, run for real: four hundred of four hundred records, twelve fields, seven duplicate clients merged, and a reconciliation report that proves it.",
              how: "The script is written, run against a copy first and then against the live database; the reconciliation is a separate pass that has to match before the job counts as done.",
            },
          ],
        },
        examples: [
          {
            title: "The script you never get round to.",
            text: "Renaming a folder of files, merging a dozen spreadsheets, pulling numbers out of a PDF: an hour of clicking becomes one command.",
          },
          {
            title: "A website.",
            text: "A landing page, a portfolio, a small shop — built, checked in a browser and left in your folder ready to publish.",
          },
          {
            title: "A fix in what you already have.",
            text: "Point it at your project and describe the bug or the feature. It works in your repository, runs your checks and leaves a commit; nothing goes anywhere without you.",
          },
          {
            title: "The chore that repeats.",
            text: "Dependency updates, release notes, the tests nobody wrote, the old code nobody wants to touch.",
          },
          {
            title: "A small tool for the team.",
            text: "A form that writes into a spreadsheet, a bot that answers the same three questions, an internal page that replaces a shared file.",
          },
        ],
        hardCases: {
          title: "The hard cases",
          items: [
            {
              title: "Five projects at once.",
              text: "Five repositories on one machine, each with its own pipeline: a request becomes a ticket, the ticket is analysed, planned, built, reviewed and tested, and comes back as a commit. One project refactors, another fixes a bug, a third adds a feature — they do not queue behind each other. Start it on Monday and come back on Friday to work that is finished, with a record of what was done and why.",
            },
            {
              title: "From a request to a release.",
              text: "A customer asks for something on Monday morning. By the time you look, it has become a plan, the plan has become code in your repository, the code has been through reviewers and a tester, and the checks your project already had have run. What comes back is a finished ticket and a commit you can read, not a to-do list with a question attached.",
            },
            {
              title: "The work nobody wants.",
              text: "The migration that touches four hundred files, the tests nobody wrote, the dependency upgrade that breaks three things. Too big for an afternoon and too boring to enjoy: it goes ticket by ticket, checks each one, and does not stop halfway because it got bored.",
            },
          ],
        },
      },
      documents: {
        title: "MahBot — documents",
        description:
          "Contracts, invoices, reports, presentations, spreadsheets and forms — read, filled in, edited and produced as finished files.",
        heading: "Documents",
        intro:
          "The documents your work is made of: contracts and invoices, reports and presentations, spreadsheets and forms. MahBot reads them, fills in your own template, edits what already exists and produces a finished file.",
        exchanges: {
          title: "What you ask, what you get",
          items: [
            {
              request: "Here is a folder of forty supply contracts, some of them scans. I need a table: term, auto-renewal, penalties — and separately, where the terms are worse than our standard ones.",
              answer: "Forty rows. Six renew themselves, eleven carry a penalty above your standard — marked. A second file with the source for every row: which contract, which page. Three of them were scans.",
              how: "Each file is read on its own, the terms are pulled out and compared with your standard; scans are read as images.",
            },
            {
              request: "Put the annual report together: four departments, twelve months each, all in different formats. Same shape as last year's.",
              answer: "A thirty-four page report, eighteen charts, a fourteen slide deck. Three clients spelled three ways, merged into one. Where the departments disagree, the differences are listed on their own page rather than averaged away.",
              how: "Four workbooks are read and brought to one structure, the figures are reconciled, and the document is assembled from your previous year's shape.",
            },
            {
              request: "I have two hundred letters from contractors over the year. I need to know what we promised whom, and what is still open.",
              answer: "A table of two hundred rows: contractor, what was promised, by when, status. Thirty-one promises with no closing letter, in their own list. Every line links back to the letter it came from.",
              how: "The letters are read through the same self-written mail tool, the promises and dates are pulled out, and every statement keeps a link to its source.",
            },
          ],
        },
        examples: [
          {
            title: "Your template, filled in.",
            text: "Send the template once. After that the contract, the invoice or the letter comes out with the right names, dates and numbers in the right places.",
          },
          {
            title: "A report out of a spreadsheet.",
            text: "Raw numbers in, a readable report out — the same structure every month, without the copy and paste.",
          },
          {
            title: "A presentation from an outline.",
            text: "A few lines about what you want to say become slides with the text in place, ready for you to finish.",
          },
          {
            title: "The pile of PDFs.",
            text: "Merge, split, rotate, crop, resize, pull the text out, fill in the form fields: a whole folder at once instead of one at a time.",
          },
          {
            title: "An edit that does not break the file.",
            text: "A clause in a contract, a row in a spreadsheet, a slide in a deck: the original stays as it was and the new version is a separate file.",
          },
        ],
        hardCases: {
          title: "The hard cases",
          items: [
            {
              title: "Two hundred contracts.",
              text: "Two hundred supplier contracts, each from a different template. Ask for the ones that renew themselves, the notice periods, the penalties — and get a table with the answer and the page it came from in every file, plus the three contracts that say something the others do not.",
            },
            {
              title: "The annual report.",
              text: "Twelve months of spreadsheets from four departments, four different layouts, three ways of spelling the same client. The numbers get reconciled, the differences get flagged rather than smoothed over, and out come the report and the deck that goes with it — in last year's structure, so the comparison still means something.",
            },
            {
              title: "The data room.",
              text: "A folder of PDFs, a deadline and one question that needs an answer across all of them. Read everything, pull out the obligations, the dates and the amounts, and put them where a person can check them — with the source beside every line, because here a number without a source is a liability.",
            },
          ],
        },
      },
      media: {
        title: "MahBot — media",
        description:
          "Photos cleaned up, backgrounds cut out, creatives made from a brief, clips cut and assembled — images and video made and edited for you.",
        heading: "Media",
        intro:
          "Product shots, posts, creatives, clips. MahBot retouches and resizes what you already have, makes new images from a description, and assembles video.",
        exchanges: {
          title: "What you ask, what you get",
          items: [
            {
              request: "Four hundred product photos, taken at different times on different backgrounds. I need one look: white background, the same frame, 1200×1200. And new photos should come out the same way.",
              answer: "Four hundred photos: three hundred and ninety-seven brought to one look, three rejected — the product is cut off at the edge. Drop new photos into the inbox folder and the same chain runs.",
              how: "One chain of operations is applied to the whole folder; results land in a new folder and the originals are not touched.",
            },
            {
              request: "I need a launch kit: a 1200×628 banner, a square for social, a story, a cover for the article. One style, dark background, product on the right.",
              answer: "Twelve files across four sizes, one style. Three variants per size, so there is something to choose from. Sources in the folder.",
              how: "Variants are generated from the description, the ones whose composition matches the brief are kept, and they are delivered as one set.",
            },
            {
              request: "Here is a forty-minute webinar recording. I need a ninety-second clip: the best moments, captions with the speakers' names, music under the voice, and a thirty-second version for stories.",
              answer: "Two clips, ninety and thirty seconds, six and three moments. Captions with names, music on its own track below the voice. mp4, rendered on your machine.",
              how: "The recording is broken into fragments with a transcript, the strong moments are chosen, the cut, the captions and the audio are assembled into a composition and rendered locally.",
            },
          ],
        },
        examples: [
          {
            title: "The product photo.",
            text: "Crop, straighten, fix the colour, sharpen, resize for the marketplace: exactly the same way every time, a whole folder at once.",
          },
          {
            title: "The background.",
            text: "Cut the subject out of the photo and put it on white, on a colour, on a new scene.",
          },
          {
            title: "Ten versions of one idea.",
            text: "Describe the creative you need and choose from a set of variants — a banner, a post, an illustration for an article.",
          },
          {
            title: "A photo in another light.",
            text: "Take an image you already like and ask for it in a different light, a different season, a different mood.",
          },
          {
            title: "The clip.",
            text: "Trim a recording, put titles and music on it and render it on your own machine, with no upload and no queue — or describe a shot and get a short clip made for you.",
          },
        ],
        hardCases: {
          title: "The hard cases",
          items: [
            {
              title: "Four hundred photographs.",
              text: "Taken over three years by four people, on four different backgrounds. Brought to one look: the same crop, the same white, the same shadow, the same sharpness — and the same thing happens to every new photograph that arrives, without anyone opening an editor.",
            },
            {
              title: "One idea, every format.",
              text: "The wide banner, the square post, the story, the printed page, the thumbnail nobody looks at twice. One brief, one idea, and the idea recomposed for each size rather than cropped into it — with the text where it belongs at that size, and a set of versions to choose from instead of one take-it-or-leave-it.",
            },
            {
              title: "The film.",
              text: "Footage from a phone and a voice recorded in a kitchen. The clip is assembled on your own machine: the cuts, the titles, the lower third with the client's name, the music under the voice, three versions at three lengths for three places — rendered here, with no upload and no queue.",
            },
          ],
        },
      },
    },
    getTitle: "How to get it",
    getLede: "One line in your terminal installs the program.",
    howTitle: "How it works",
    how: [
      "One agent is the whole conversation. You say what you need; it works out what has to happen and gets it done — itself, or through the agents that fit.",
      "Other people can be brought in. Each gets their own agent, with the capabilities you give them.",
    ],
    unixLabel: "macOS and Linux",
    winLabel: "Windows (PowerShell)",
    copyLabel: "Copy the command:",
    copyDone: "Copied",
    copyError: "Could not copy. Select the command and copy it by hand.",
    repositoryLabel: "Repository",
    releaseLabel: (version) => `MahBot ${version} — latest release on GitHub`,
  },
  ru: {
    locale: "ru_RU",
    languageName: "Русский",
    title: "MahBot — ваша команда цифровых сотрудников",
    description:
      "Открытая агентная система, которая работает на вашем компьютере: автоматизации, софт, документы и медиа. Ставится одной командой.",
    skip: "Перейти к содержимому",
    languagesLabel: "Язык",
    youLabel: "Вы",
    botLabel: "MahBot",
    howLabel: "Как",
    eyebrow: "Открыто. Бесплатно.",
    tagline: "Ваши агенты",
    lede: "Масштабируемая команда цифровых сотрудников — под любые задачи.",
    cta: "Начать",
    whatTitle: "Что это",
    what: [
      "MahBot — бесплатная агентная система с открытым кодом, которая работает на вашем компьютере. Одна команда ставит её как одну программу, без файлов настройки, которые нужно писать руками.",
      "Интеллект ассистента берётся из модели, которую подключаете вы: OpenRouter по умолчанию или любой OpenAI-совместимый эндпоинт для чата. MahBot — система вокруг модели, а не сама модель.",
      "Работать с ним можно через приложение на компьютере, собственного Telegram-бота и голос (по умолчанию выключен). У всех трёх общее состояние: задача, начатая в одном месте, продолжается в другом.",
    ],
    doesTitle: "Что он делает",
    does: [
      {
        title: "Автоматизации",
        body: "Рутинная работа делается без вас: входящие разобраны и отвечены, недельные отчёты написаны и отправлены, проект движется, пока вы заняты другим, — он берёт задачу и приносит готовый результат, а не напоминание сделать её. А то, для чего нет готового подключения, он собирает сам — небольшой инструмент под ваш сервис, по запросу.",
        page: "automations",
        more: "Узнать больше",
        moreLabel: "Узнать больше об автоматизациях",
      },
      {
        title: "Софт",
        body: "Дайте ему задачу — и он запускает конвейер разработки: работа разбивается на тикеты, уходит специализированным агентам, а каждый результат проверяют ревьюеры и тестировщик, прежде чем он будет принят. Дальше он идёт сам — на выходе готовая работа, а не отчёт о ходе.",
        page: "software",
        more: "Узнать больше",
        moreLabel: "Узнать больше о софте",
      },
      {
        title: "Документы",
        body: "Договоры, счета, отчёты, презентации, таблицы, формы: прочитать файл, заполнить свой шаблон, отредактировать существующий, получить готовый документ. Word, Excel, PowerPoint и PDF.",
        page: "documents",
        more: "Узнать больше",
        moreLabel: "Узнать больше о документах",
      },
      {
        title: "Медиа",
        body: "Отретушировать фотографию, собрать креатив по брифу, сверстать страницу, смонтировать ролик — изображения и видео создаются и редактируются за вас.",
        page: "media",
        more: "Узнать больше",
        moreLabel: "Узнать больше о медиа",
      },
    ],
    back: "Вернуться к обзору",
    pages: {
      automations: {
        title: "MahBot — автоматизации",
        description:
          "Рутинная работа по расписанию: отчёты, документы, наблюдение и подключения к сервисам, которыми вы уже пользуетесь.",
        heading: "Автоматизации",
        intro:
          "Опишите задачу один раз и скажите, когда её выполнять. Дальше MahBot делает её сам и приносит готовый результат, а не напоминание сделать всё вручную.",
        exchanges: {
          title: "Что просите — что получаете",
          items: [
            {
              request: "С понедельника по пятницу к девяти утра у меня должен быть разобранный входящий: что важно, что можно не читать, на что я уже ответил. Черновики ответов на типовые письма — тоже.",
              answer: "К девяти: сорок–шестьдесят писем разложены по трём спискам, восемь типовых ответов уже отправлены по вашему правилу, четыре письма помечены как «нужно ваше решение».",
              how: "По расписанию агент подключается к вашему ящику через инструмент, который сам написал под вашего провайдера, разбирает письма и готовит черновики; отправка идёт по правилу, которое вы с ним согласовали.",
            },
            {
              request: "Первого числа каждого месяца собирай счета из папки, сверяй с выпиской из банка, расхождения — отдельным файлом. И следи, чтобы ни один счёт не потерялся.",
              answer: "Март: тридцать четыре счёта, тридцать два сошлись, по двум расхождение на 1 200 и 340. Один счёт вообще не был файлом — нашёлся сканом в почте, приложен.",
              how: "Раз в месяц агент читает папку и выписку, сопоставляет суммы, а недостающее ищет в почте; расхождения перечисляет, а не сглаживает.",
            },
            {
              request: "Следи за тремя конкурентами: цены, новые продукты, вакансии. Раз в неделю — короткая сводка, что изменилось. Если что-то серьёзное — сразу.",
              answer: "Понедельник, девять: полстраницы изменений. В четверг написал отдельно: у второго конкурента на сайте появился новый прайс, ниже вашего.",
              how: "Раз в неделю агент обходит сайты, сравнивает с прошлой неделей и присылает только то, что действительно изменилось; серьёзное уходит сразу и отдельно.",
            },
          ],
        },
        examples: [
          {
            title: "Недельный отчёт.",
            text: "Каждую неделю он берёт цифры из вашей таблицы, пишет отчёт в привычном вам формате и кладёт туда, где он нужен.",
          },
          {
            title: "Наблюдение, которое не дремлет.",
            text: "Цена у конкурента, открывшаяся запись, страница, которая должна измениться: он проверяет по расписанию и говорит только тогда, когда действительно что-то изменилось.",
          },
          {
            title: "Бумаги, которые возвращаются каждый месяц.",
            text: "Счета, заявления, типовые письма: ваш шаблон заполнен новыми данными, готовый документ ждёт подписи.",
          },
          {
            title: "Утренняя сводка.",
            text: "Что нового в вашей области, на вашем рынке, в вашей почте: прочитано до того, как вы сели за работу, и подано коротко.",
          },
          {
            title: "Сроки.",
            text: "Бумаги к сроку готовы заранее, а вы узнаёте об этом, только если нужно ваше решение.",
          },
        ],
        integrations: {
          title: "Интеграции",
          text: "Большая часть этой работы живёт в чужих системах: почта, CRM, внутренняя система, сайт, у которого нет никакого API. MahBot не ждёт готового плагина: попросите — и он напишет подключение сам, небольшим инструментом к сервису или через браузер, в котором вы уже вошли. Если это можно сделать через API или руками в браузере, это можно поставить на расписание.",
        },
        hardCases: {
          title: "Сложные задачи",
          items: [
            {
              title: "Весь офис, а не одна задача.",
              text: "Десяток небольших автоматизаций, работающих вместе: входящие разобраны до того, как вы сели, обещанное на прошлой неделе подготовлено, счета за месяц собраны, недельный отчёт написан, бумаги к сроку готовы за неделю до него. Каждая по отдельности мелочь. Вместе — почти вся канцелярская работа недели.",
            },
            {
              title: "Закрытие месяца.",
              text: "Счета приходят в PDF и фотографиями, выписка — файлом. Всё сопоставляется, строки выписки без счёта помечаются, сводка для бухгалтера собирается, а месяц оказывается в папке с понятным названием. Раз в месяц — помнит об этом кто-нибудь или нет.",
            },
            {
              title: "Пришёл новый клиент.",
              text: "В папке, за которой он следит, появляется подписанный договор. Создаётся папка, договор подшивается, приветственное письмо пишется по вашему шаблону, встреча-старт ставится в календарь, первый счёт готовится к дате из договора. Одни и те же шаги в одном и том же порядке — и единственный шаг, где нужен человек, это тот, где спрашивают вас.",
            },
          ],
        },
      },
      software: {
        title: "MahBot — софт",
        description:
          "Конвейер разработки в вашей папке: тикеты, специализированные агенты, ревьюеры и тестировщик — на выходе готовая работа, а не отчёт о ходе.",
        heading: "Софт",
        intro:
          "Отдайте ему задачу так, как отдали бы команде: сайт, скрипт, который экономит час в неделю, исправление в том, что уже работает. Он разбивает работу на тикеты, передаёт их специализированным агентам, и каждый результат проверяется, прежде чем считается готовым.",
        exchanges: {
          title: "Что просите — что получаете",
          items: [
            {
              request: "Веди разработку пяти проектов параллельно: shop-api, billing, admin, mobile-backend и internal-tools. Задачи буду кидать в доску. Мне нужен результат, а не отчёты.",
              answer: "Пять репозиториев, у каждого своя доска и свой конвейер. За неделю: двадцать три тикета закрыто, пять в работе. У каждого — коммит и запись, кто что проверил.",
              how: "Пять рабочих папок, у каждой свой конвейер: анализ, план, разработка, ревью, тесты. Тикеты не стоят в общей очереди.",
            },
            {
              request: "Клиент просит в личном кабинете кнопку, которая выгружает все его заказы в Excel. Сделай и выкати.",
              answer: "Кнопка «Экспорт» в кабинете, файл собирается из базы, двенадцать тысяч заказов выгружаются за три секунды. Тесты на пустой список и на сто тысяч строк. Коммит отправлен в ваш репозиторий.",
              how: "Аналитик разбирает запрос, инженер пишет код и тесты, ревьюеры и тестировщик проверяют, ваши собственные проверки прогоняются в конце.",
            },
            {
              request: "У нас четыреста файлов, которые надо перенести со старой CRM. Перенеси, ничего не потеряй и покажи, что не потеряли.",
              answer: "Миграция, прогнанная по-настоящему: четыреста из четырёхсот записей, двенадцать полей, семь дублей клиентов сведены, отчёт сверки в подтверждение.",
              how: "Скрипт пишется, прогоняется сначала на копии, потом на боевой базе; сверка — отдельный проход, и без её совпадения работа не считается сделанной.",
            },
          ],
        },
        examples: [
          {
            title: "Скрипт, до которого не доходят руки.",
            text: "Переименовать папку файлов, свести десяток таблиц, вытащить цифры из PDF: час кликов превращается в одну команду.",
          },
          {
            title: "Сайт.",
            text: "Лендинг, портфолио, небольшой магазин: собран, проверен в браузере и лежит в вашей папке готовым к публикации.",
          },
          {
            title: "Исправление в том, что уже есть.",
            text: "Укажите на свой проект и опишите ошибку или нужную возможность. Он работает в вашем репозитории, прогоняет ваши проверки и оставляет коммит — дальше ничего не уходит без вас.",
          },
          {
            title: "Работа, которая повторяется.",
            text: "Обновления зависимостей, заметки к релизу, тесты, которые никто не написал, старый код, к которому никто не хочет подходить.",
          },
          {
            title: "Небольшой инструмент для команды.",
            text: "Форма, которая пишет в таблицу, бот, отвечающий на три одних и тех же вопроса, внутренняя страница вместо общего файла.",
          },
        ],
        hardCases: {
          title: "Сложные задачи",
          items: [
            {
              title: "Пять проектов сразу.",
              text: "Пять репозиториев на одной машине, у каждого свой конвейер: запрос становится тикетом, тикет проходит анализ, планирование, разработку, ревью и тесты и возвращается коммитом. Один проект переписывается, другой чинит ошибку, третий обрастает возможностями — они не стоят друг за другом в очереди. Запустите в понедельник и вернитесь в пятницу к готовой работе с записью о том, что и почему было сделано.",
            },
            {
              title: "От запроса до релиза.",
              text: "Клиент что-то попросил в понедельник утром. К тому моменту, как вы посмотрите, это уже план, план уже код в вашем репозитории, код прошёл через ревьюеров и тестировщика, а проверки, которые в проекте уже были, отработали. На выходе — закрытый тикет и коммит, который можно прочитать, а не список дел с вопросом в конце.",
            },
            {
              title: "Работа, за которую никто не берётся.",
              text: "Миграция на четыреста файлов, тесты, которые никто не написал, обновление зависимости, ломающее три вещи. Слишком много на один вечер и слишком скучно, чтобы получать удовольствие: он идёт тикет за тикетом, проверяет каждый и не бросает на середине, потому что надоело.",
            },
          ],
        },
      },
      documents: {
        title: "MahBot — документы",
        description:
          "Договоры, счета, отчёты, презентации, таблицы и формы — прочитать, заполнить, отредактировать и получить готовым файлом.",
        heading: "Документы",
        intro:
          "Документы, из которых состоит работа: договоры и счета, отчёты и презентации, таблицы и формы. MahBot читает их, заполняет ваш собственный шаблон, правит то, что уже есть, и отдаёт готовый файл.",
        exchanges: {
          title: "Что просите — что получаете",
          items: [
            {
              request: "Вот папка с сорока договорами поставки, часть — сканы. Нужна таблица: срок, автопродление, штрафы, и отдельно — где условия хуже наших стандартных.",
              answer: "Сорок строк. У шести автопродление, у одиннадцати штраф выше вашего стандарта — помечены. Второй файл — источник по каждой строке: какой договор, какая страница. Три договора были сканами.",
              how: "Каждый файл читается отдельно, условия вытаскиваются и сверяются с вашим стандартом; сканы читаются как изображения.",
            },
            {
              request: "Собери годовой отчёт: четыре отдела, у каждого двенадцать месяцев, форматы разные. Как в прошлогоднем.",
              answer: "Отчёт на тридцать четыре страницы, восемнадцать графиков, презентация на четырнадцать слайдов. Три клиента записаны по-разному — сведены в одного. Где отделы расходятся, расхождения перечислены отдельной страницей, а не усреднены.",
              how: "Четыре книги читаются и приводятся к одной структуре, цифры сводятся, документ собирается по прошлогоднему образцу.",
            },
            {
              request: "У меня двести писем от подрядчиков за год. Нужно понять, кому что мы обещали и что до сих пор не закрыто.",
              answer: "Таблица на двести строк: подрядчик, что обещали, к какому сроку, статус. Тридцать одно обещание без закрывающего письма — отдельным списком. У каждой строки ссылка на письмо, откуда она взята.",
              how: "Письма читаются тем же самописным инструментом к почте, обещания и сроки вытаскиваются, у каждого утверждения остаётся ссылка на источник.",
            },
          ],
        },
        examples: [
          {
            title: "Ваш шаблон, заполненный.",
            text: "Отправьте шаблон один раз. Дальше договор, счёт или письмо выходят с нужными именами, датами и суммами на своих местах.",
          },
          {
            title: "Отчёт из таблицы.",
            text: "На входе сырые цифры, на выходе читаемый отчёт — каждый месяц в одной и той же структуре, без копирования и вставки.",
          },
          {
            title: "Презентация из плана.",
            text: "Несколько строк о том, что вы хотите сказать, превращаются в слайды с расставленным текстом — остаётся доработать.",
          },
          {
            title: "Стопка PDF.",
            text: "Объединить, разделить, повернуть, обрезать, изменить размер, вытащить текст, заполнить поля формы: целой папкой разом вместо одного за другим.",
          },
          {
            title: "Правка, после которой файл не ломается.",
            text: "Пункт в договоре, строка в таблице, слайд в презентации: исходный файл остаётся как был, новая версия — отдельный файл.",
          },
        ],
        hardCases: {
          title: "Сложные задачи",
          items: [
            {
              title: "Двести договоров.",
              text: "Двести договоров с поставщиками, каждый по своему шаблону. Спросите про автоматическое продление, сроки уведомления, штрафы — и получите таблицу с ответом и страницей, откуда он взят, по каждому файлу, плюс три договора, которые говорят не то, что остальные.",
            },
            {
              title: "Годовой отчёт.",
              text: "Двенадцать месяцев таблиц из четырёх отделов, четыре разных формата, три варианта написания одного и того же клиента. Цифры сводятся, расхождения не замазываются, а помечаются, и на выходе — отчёт и презентация к нему, в прошлогодней структуре, чтобы сравнение что-то значило.",
            },
            {
              title: "Папка для проверки.",
              text: "Папка PDF, срок и один вопрос, на который нужен ответ по всем сразу. Прочитать всё, вытащить обязательства, даты и суммы и разложить так, чтобы человек мог проверить, — с источником рядом с каждой строкой: здесь цифра без источника — это риск.",
            },
          ],
        },
      },
      media: {
        title: "MahBot — медиа",
        description:
          "Фотографии в порядок, фон вырезан, креатив по брифу, ролик смонтирован — изображения и видео создаются и редактируются за вас.",
        heading: "Медиа",
        intro:
          "Фотографии товара, посты, креативы, ролики. MahBot ретуширует и меняет размер того, что уже есть, создаёт новые изображения по описанию и монтирует видео.",
        exchanges: {
          title: "Что просите — что получаете",
          items: [
            {
              request: "Четыреста фото товаров, сняты в разное время на разные фоны. Нужен один вид: белый фон, одинаковый кадр, 1200×1200. И новые фото должны получаться такими же.",
              answer: "Четыреста фото: триста девяносто семь приведены к одному виду, три отбракованы — товар обрезан по краю. Новые фото кладёте в папку «входящие», цепочка та же.",
              how: "Одна цепочка операций применяется ко всей папке; результат — в новой папке, исходники не изменяются.",
            },
            {
              request: "Нужен комплект для запуска: баннер 1200×628, квадрат для соцсетей, сторис, обложка для статьи. Один стиль, тёмный фон, продукт справа.",
              answer: "Двенадцать файлов в четырёх размерах, один стиль. По три варианта на размер — есть из чего выбрать. Исходники в папке.",
              how: "Варианты генерируются по описанию, отбираются те, где композиция соответствует брифу, и складываются в один комплект.",
            },
            {
              request: "Вот запись вебинара на сорок минут. Нужен ролик на девяносто секунд: лучшие моменты, титры с именами спикеров, музыка тише голоса, и версия на тридцать секунд для сторис.",
              answer: "Два ролика: девяносто и тридцать секунд, шесть и три момента. Титры с именами, музыка на отдельной дорожке ниже голоса. mp4, рендер у вас на машине.",
              how: "Запись разбирается на фрагменты с расшифровкой, выбираются сильные места, монтаж, титры и звук собираются в композицию и рендерятся локально.",
            },
          ],
        },
        examples: [
          {
            title: "Фотография товара.",
            text: "Обрезать, выровнять, поправить цвет, повысить резкость, подогнать под маркетплейс: каждый раз одинаково, целой папкой за один заход.",
          },
          {
            title: "Фон.",
            text: "Вырезать объект из фотографии и поставить на белый, на цвет, на новую сцену.",
          },
          {
            title: "Десять версий одной идеи.",
            text: "Опишите нужный креатив и выберите из набора вариантов — баннер, пост, иллюстрация к статье.",
          },
          {
            title: "Фотография в другом свете.",
            text: "Возьмите изображение, которое уже нравится, и попросите его в другом свете, в другом сезоне, в другом настроении.",
          },
          {
            title: "Ролик.",
            text: "Обрезать запись, наложить титры и музыку и отрендерить у себя на машине — без загрузки на сервис и без очереди. Или опишите кадр и получите короткий ролик.",
          },
        ],
        hardCases: {
          title: "Сложные задачи",
          items: [
            {
              title: "Четыреста фотографий.",
              text: "Сняты за три года четырьмя людьми на четырёх разных фонах. Приводятся к одному виду: тот же кадр, тот же белый, та же тень, та же резкость — и то же самое происходит с каждой новой фотографией, без того чтобы кто-то открывал редактор.",
            },
            {
              title: "Одна идея во всех форматах.",
              text: "Широкий баннер, квадратный пост, сторис, печатная страница, миниатюра, на которую никто не смотрит дважды. Один бриф, одна идея — и идея пересобрана под каждый размер, а не обрезана под него: текст там, где ему место при этом размере, и набор версий на выбор вместо одной-единственной.",
            },
            {
              title: "Фильм.",
              text: "Съёмка с телефона и голос, записанный на кухне. Ролик собирается у вас на машине: склейки, титры, плашка с именем клиента, музыка на уровне ниже голоса, три версии трёх длин для трёх площадок — отрендерено здесь, без загрузки на сервис и без очереди.",
            },
          ],
        },
      },
    },
    getTitle: "Как получить",
    getLede: "Одна строка в терминале — и программа установлена.",
    howTitle: "Как это работает",
    how: [
      "Один агент — весь разговор. Вы говорите, что нужно; он решает, что для этого сделать, и доводит дело до конца — сам или через тех агентов, что подходят.",
      "Других людей можно подключить. У каждого будет свой агент — с теми возможностями, которые вы ему дадите.",
    ],
    unixLabel: "macOS и Linux",
    winLabel: "Windows (PowerShell)",
    copyLabel: "Скопировать команду:",
    copyDone: "Скопировано",
    copyError: "Не удалось скопировать. Выделите команду и скопируйте вручную.",
    repositoryLabel: "Репозиторий",
    releaseLabel: (version) => `MahBot ${version} — последний релиз на GitHub`,
  },
  es: {
    locale: "es_ES",
    languageName: "Español",
    title: "MahBot — tu propio equipo de empleados digitales",
    description:
      "Sistema agéntico de código abierto que se ejecuta en tu propio ordenador: automatizaciones, software, documentos y multimedia. Se instala con un comando.",
    skip: "Ir al contenido",
    languagesLabel: "Idioma",
    youLabel: "Tú",
    botLabel: "MahBot",
    howLabel: "Cómo",
    eyebrow: "Abierto. Gratis.",
    tagline: "Tus propios agentes",
    lede: "Un equipo escalable de empleados digitales para todo lo que necesites.",
    cta: "Empezar",
    whatTitle: "Qué es",
    what: [
      "MahBot es un sistema agéntico de código abierto y gratis que se ejecuta en tu propio ordenador. Un solo comando lo instala como un único programa, sin archivos de configuración que escribir a mano.",
      "La inteligencia del asistente viene de un proveedor de modelos que aportas tú: OpenRouter por defecto, o cualquier endpoint compatible con OpenAI para el chat. MahBot es el sistema alrededor del modelo, no el modelo.",
      "Trabajas con él desde una aplicación de escritorio, tu propio bot de Telegram y la voz (desactivada por defecto). Los tres comparten un mismo estado: una tarea empezada en uno continúa en otro.",
    ],
    doesTitle: "Qué hace",
    does: [
      {
        title: "Automatizaciones",
        body: "El trabajo rutinario se hace sin ti: la bandeja de entrada revisada y contestada, los informes semanales escritos y enviados, un proyecto que sigue avanzando mientras estás en otra cosa — coge el encargo y te trae el resultado terminado, no un recordatorio para que lo hagas. Y lo que no tiene conectado, lo construye él mismo: una pequeña herramienta para el servicio que ya usas, escrita a petición.",
        page: "automations",
        more: "Saber más",
        moreLabel: "Saber más sobre automatizaciones",
      },
      {
        title: "Software",
        body: "Le das un encargo y pone en marcha un proceso de desarrollo: el trabajo se divide en tickets, se reparte entre agentes especializados y revisores y un probador comprueban cada resultado antes de darlo por terminado. Sigue por su cuenta: lo que vuelve es trabajo terminado, no un informe de progreso.",
        page: "software",
        more: "Saber más",
        moreLabel: "Saber más sobre software",
      },
      {
        title: "Documentos",
        body: "Contratos, facturas, informes, presentaciones, hojas de cálculo, formularios: leer un archivo, rellenar tu propia plantilla, editar uno existente y obtener un documento terminado. Word, Excel, PowerPoint y PDF.",
        page: "documents",
        more: "Saber más",
        moreLabel: "Saber más sobre documentos",
      },
      {
        title: "Multimedia",
        body: "Retoca una foto, crea una pieza a partir de un brief, maqueta una página, monta un clip: las imágenes y los vídeos se crean y se editan para ti.",
        page: "media",
        more: "Saber más",
        moreLabel: "Saber más sobre multimedia",
      },
    ],
    back: "Volver al resumen",
    pages: {
      automations: {
        title: "MahBot — automatizaciones",
        description:
          "El trabajo rutinario según un calendario: informes, documentos, vigilancia y conexiones con los servicios que ya usas.",
        heading: "Automatizaciones",
        intro:
          "Describe la tarea una vez y di cuándo hay que hacerla. A partir de ahí MahBot la hace por su cuenta y te trae el resultado, no un recordatorio para que lo hagas tú.",
        exchanges: {
          title: "Lo que pides, lo que recibes",
          items: [
            {
              request: "De lunes a viernes, a las nueve, quiero la bandeja ya ordenada: lo que importa, lo que puedo saltarme y lo que ya he contestado. Y borradores para las respuestas de siempre.",
              answer: "A las nueve: de cuarenta a sesenta correos repartidos en tres listas, ocho respuestas de siempre ya enviadas según tu regla, cuatro marcados como «necesita tu decisión».",
              how: "Según el calendario, el agente se conecta a tu buzón con una herramienta que él mismo escribió para tu proveedor, ordena el correo y prepara los borradores; el envío sigue la regla que acordaste con él.",
            },
            {
              request: "El día uno de cada mes, recoge las facturas de la carpeta, compáralas con el extracto del banco y pon las diferencias en su propio archivo. Y que no se pierda ninguna factura.",
              answer: "Marzo: treinta y cuatro facturas, treinta y dos cuadran, dos con diferencia de 1.200 y 340. Una factura no era un archivo: apareció escaneada en el correo y se adjuntó.",
              how: "Una vez al mes el agente lee la carpeta y el extracto, cuadra los importes y busca en el correo lo que falta; las diferencias se listan, no se disimulan.",
            },
            {
              request: "Vigila a tres competidores: precios, productos nuevos, ofertas de empleo. Un resumen corto a la semana de lo que ha cambiado. Si pasa algo serio, avísame en el momento.",
              answer: "Lunes, nueve: media página de cambios. El jueves escribió aparte: el segundo competidor ha publicado una lista de precios nueva, más baja que la tuya.",
              how: "Una vez a la semana el agente recorre las webs, las compara con la semana anterior y envía solo lo que de verdad ha cambiado; lo serio sale solo, en el momento.",
            },
          ],
        },
        examples: [
          {
            title: "El informe semanal.",
            text: "Cada semana coge los números de tu hoja de cálculo, escribe el informe en el formato que usas y lo deja donde lo necesitas.",
          },
          {
            title: "La vigilancia que no parpadea.",
            text: "El precio de un competidor, una reserva que se abre, una página que debería cambiar: lo comprueba según el calendario y solo avisa cuando de verdad ha cambiado algo.",
          },
          {
            title: "El papeleo que vuelve cada mes.",
            text: "Facturas, solicitudes, cartas tipo: tu plantilla rellenada con los datos nuevos y el documento terminado, listo para firmar.",
          },
          {
            title: "El resumen de la mañana.",
            text: "Lo que ha pasado en tu sector, en tu mercado, en tu correo: leído antes de que te sientes y servido en versión corta.",
          },
          {
            title: "Los plazos.",
            text: "Los papeles de un plazo están listos por adelantado, y solo te enteras si hace falta que decidas algo.",
          },
        ],
        integrations: {
          title: "Integraciones",
          text: "Casi todo este trabajo vive en sistemas de otros: el correo, un CRM, una herramienta interna, una web que no tiene API. MahBot no espera a que exista un complemento: se lo pides y escribe la conexión él mismo, con una pequeña herramienta que habla con el servicio o manejando el navegador en el que ya tienes la sesión abierta. Si se puede hacer por una API o a mano en el navegador, se puede poner en un calendario.",
        },
        hardCases: {
          title: "Los casos difíciles",
          items: [
            {
              title: "Toda la oficina, no una tarea.",
              text: "Una docena de automatizaciones pequeñas trabajando juntas: la bandeja ordenada antes de que te sientes, lo prometido la semana pasada preparado, las facturas del mes reunidas, el informe semanal escrito, los papeles de un plazo listos con una semana de antelación. Cada una es poca cosa. Juntas son casi todo el trabajo administrativo de una semana.",
            },
            {
              title: "El cierre del mes.",
              text: "Las facturas llegan en PDF y en fotos, el extracto del banco en un archivo. Se concilian, las líneas del extracto sin factura se marcan, se prepara el resumen que pide tu contable y el mes entero acaba en una carpeta con un nombre que dice lo que es. Una vez al mes, lo recuerde alguien o no.",
            },
            {
              title: "Llega un cliente nuevo.",
              text: "Un contrato firmado aparece en la carpeta que vigila. Se crea la carpeta, se archiva el contrato, se escribe la carta de bienvenida con tu plantilla, se pone en la agenda la reunión de arranque y se prepara la primera factura para la fecha que dice el contrato. Los mismos pasos en el mismo orden siempre, y el único paso que necesita a una persona es el que te pregunta a ti.",
            },
          ],
        },
      },
      software: {
        title: "MahBot — software",
        description:
          "Un proceso de desarrollo en tu propia carpeta: tickets, agentes especializados, revisores y un probador; vuelve trabajo terminado, no un informe de progreso.",
        heading: "Software",
        intro:
          "Dale un encargo como se lo darías a un equipo: una web, un script que te ahorra una hora a la semana, un arreglo en algo que ya existe. Divide el trabajo en tickets, se los reparte a agentes especializados y cada resultado se comprueba antes de darlo por terminado.",
        exchanges: {
          title: "Lo que pides, lo que recibes",
          items: [
            {
              request: "Lleva el desarrollo de cinco proyectos a la vez: shop-api, billing, admin, mobile-backend e internal-tools. Las tareas las dejo en el tablero. Quiero resultados, no informes.",
              answer: "Cinco repositorios, cada uno con su tablero y su proceso. En una semana: veintitrés tickets cerrados, cinco en curso. Cada uno con su commit y el registro de quién comprobó qué.",
              how: "Cinco carpetas de trabajo, cada una con su proceso: análisis, plan, desarrollo, revisión, pruebas. Los tickets no hacen cola unos detrás de otros.",
            },
            {
              request: "El cliente quiere un botón en su cuenta que exporte todos sus pedidos a Excel. Hazlo y súbelo.",
              answer: "Un botón Exportar en la cuenta, el archivo se arma desde la base, doce mil pedidos salen en tres segundos. Pruebas para lista vacía y para cien mil filas. Commit enviado a tu repositorio.",
              how: "Un analista lee la petición, un ingeniero escribe el código y las pruebas, revisores y un probador lo comprueban, y al final corren las comprobaciones de tu propio proyecto.",
            },
            {
              request: "Tenemos cuatrocientos archivos que migrar desde el CRM viejo. Pásalos al nuevo, no pierdas nada y demuéstrame que no se ha perdido nada.",
              answer: "La migración, ejecutada de verdad: cuatrocientos de cuatrocientos registros, doce campos, siete clientes duplicados fusionados y un informe de conciliación que lo demuestra.",
              how: "El script se escribe, se ejecuta primero sobre la copia y luego sobre la base real; la conciliación es una pasada aparte que tiene que cuadrar para dar el trabajo por terminado.",
            },
          ],
        },
        examples: [
          {
            title: "El script que nunca escribes.",
            text: "Renombrar una carpeta de archivos, juntar una docena de hojas de cálculo, sacar los números de un PDF: una hora de clics se convierte en un comando.",
          },
          {
            title: "Una web.",
            text: "Una página de aterrizaje, un portafolio, una tienda pequeña: construida, comprobada en el navegador y dejada en tu carpeta lista para publicar.",
          },
          {
            title: "Un arreglo en lo que ya tienes.",
            text: "Señálale tu proyecto y describe el fallo o la función que falta. Trabaja en tu repositorio, pasa tus comprobaciones y deja un commit; nada sale de ahí sin ti.",
          },
          {
            title: "La tarea que se repite.",
            text: "Actualizar dependencias, escribir las notas de la versión, las pruebas que nadie escribió, el código viejo que nadie quiere tocar.",
          },
          {
            title: "Una herramienta pequeña para el equipo.",
            text: "Un formulario que escribe en una hoja de cálculo, un bot que contesta a las mismas tres preguntas, una página interna que sustituye a un archivo compartido.",
          },
        ],
        hardCases: {
          title: "Los casos difíciles",
          items: [
            {
              title: "Cinco proyectos a la vez.",
              text: "Cinco repositorios en una máquina, cada uno con su propio proceso: una petición se convierte en un ticket, el ticket se analiza, se planifica, se construye, se revisa y se prueba, y vuelve como un commit. Un proyecto se reescribe, otro arregla un fallo, un tercero gana funciones: no hacen cola unos detrás de otros. Empieza un lunes y vuelve el viernes a trabajo terminado, con el registro de qué se hizo y por qué.",
            },
            {
              title: "De la petición a la versión.",
              text: "Un cliente pide algo un lunes por la mañana. Cuando mires, ya es un plan, el plan ya es código en tu repositorio, el código ha pasado por revisores y un probador, y las comprobaciones que tu proyecto ya tenía se han ejecutado. Lo que vuelve es un ticket cerrado y un commit que puedes leer, no una lista de tareas con una pregunta al final.",
            },
            {
              title: "El trabajo que nadie quiere.",
              text: "La migración que toca cuatrocientos archivos, las pruebas que nadie escribió, la actualización de dependencias que rompe tres cosas. Demasiado para una tarde y demasiado aburrido para disfrutarlo: va ticket a ticket, comprueba cada uno y no se para a medias porque se haya aburrido.",
            },
          ],
        },
      },
      documents: {
        title: "MahBot — documentos",
        description:
          "Contratos, facturas, informes, presentaciones, hojas de cálculo y formularios: leer, rellenar, editar y obtener un archivo terminado.",
        heading: "Documentos",
        intro:
          "Los documentos de los que está hecho tu trabajo: contratos y facturas, informes y presentaciones, hojas de cálculo y formularios. MahBot los lee, rellena tu propia plantilla, edita lo que ya existe y entrega un archivo terminado.",
        exchanges: {
          title: "Lo que pides, lo que recibes",
          items: [
            {
              request: "Aquí hay una carpeta con cuarenta contratos de suministro, algunos escaneados. Necesito una tabla: vigencia, renovación automática, penalizaciones y, aparte, dónde las condiciones son peores que las nuestras.",
              answer: "Cuarenta filas. Seis se renuevan solos, once llevan una penalización por encima de tu estándar y están marcados. Un segundo archivo con la fuente de cada fila: qué contrato, qué página. Tres eran escaneos.",
              how: "Cada archivo se lee por separado, las condiciones se extraen y se comparan con tu estándar; los escaneos se leen como imágenes.",
            },
            {
              request: "Arma el informe anual: cuatro departamentos, doce meses cada uno, todos en formatos distintos. Con la forma del año pasado.",
              answer: "Un informe de treinta y cuatro páginas, dieciocho gráficos, una presentación de catorce diapositivas. Tres clientes escritos de tres maneras, unificados en uno. Donde los departamentos no coinciden, las diferencias van en su propia página en lugar de promediarse.",
              how: "Se leen los cuatro libros y se llevan a una sola estructura, se concilian las cifras y el documento se arma con la forma del año pasado.",
            },
            {
              request: "Tengo doscientos correos de proveedores de todo el año. Necesito saber qué le prometimos a quién y qué sigue abierto.",
              answer: "Una tabla de doscientas filas: proveedor, qué se prometió, para cuándo, estado. Treinta y una promesas sin correo de cierre, en su propia lista. Cada fila enlaza al correo del que sale.",
              how: "Los correos se leen con la misma herramienta de correo que él mismo escribió, las promesas y las fechas se extraen y cada afirmación conserva el enlace a su fuente.",
            },
          ],
        },
        examples: [
          {
            title: "Tu plantilla, rellenada.",
            text: "Manda la plantilla una vez. A partir de ahí el contrato, la factura o la carta salen con los nombres, las fechas y las cifras en su sitio.",
          },
          {
            title: "Un informe a partir de una hoja de cálculo.",
            text: "Números en bruto dentro, un informe legible fuera: la misma estructura cada mes, sin copiar y pegar.",
          },
          {
            title: "Una presentación a partir de un guion.",
            text: "Unas líneas sobre lo que quieres decir se convierten en diapositivas con el texto colocado, listas para que las remates.",
          },
          {
            title: "La pila de PDF.",
            text: "Unir, dividir, girar, recortar, cambiar el tamaño, sacar el texto, rellenar los campos del formulario: una carpeta entera de una vez en lugar de uno a uno.",
          },
          {
            title: "Una edición que no rompe el archivo.",
            text: "Una cláusula de un contrato, una fila de una hoja, una diapositiva de una presentación: el original queda como estaba y la versión nueva es otro archivo.",
          },
        ],
        hardCases: {
          title: "Los casos difíciles",
          items: [
            {
              title: "Doscientos contratos.",
              text: "Doscientos contratos de proveedores, cada uno de una plantilla distinta. Pide los que se renuevan solos, los plazos de aviso, las penalizaciones, y obtén una tabla con la respuesta y la página de donde sale en cada archivo, más los tres contratos que dicen algo que los demás no dicen.",
            },
            {
              title: "El informe anual.",
              text: "Doce meses de hojas de cálculo de cuatro departamentos, cuatro formatos distintos, tres maneras de escribir el mismo cliente. Las cifras se concilian, las diferencias se marcan en lugar de disimularse, y salen el informe y la presentación que lo acompaña, con la estructura del año pasado para que la comparación siga significando algo.",
            },
            {
              title: "La carpeta de revisión.",
              text: "Una carpeta de PDF, una fecha límite y una pregunta que necesita respuesta en todos ellos. Leerlo todo, sacar las obligaciones, las fechas y los importes y ponerlos donde una persona pueda comprobarlos, con la fuente al lado de cada línea: aquí una cifra sin fuente es un riesgo.",
            },
          ],
        },
      },
      media: {
        title: "MahBot — multimedia",
        description:
          "Fotos retocadas, fondos recortados, piezas creadas a partir de un brief, clips montados: imágenes y vídeo creados y editados para ti.",
        heading: "Multimedia",
        intro:
          "Fotos de producto, publicaciones, piezas, clips. MahBot retoca y cambia de tamaño lo que ya tienes, crea imágenes nuevas a partir de una descripción y monta vídeo.",
        exchanges: {
          title: "Lo que pides, lo que recibes",
          items: [
            {
              request: "Cuatrocientas fotos de producto, hechas en momentos distintos y sobre fondos distintos. Quiero un solo aspecto: fondo blanco, el mismo encuadre, 1200×1200. Y que las fotos nuevas salgan igual.",
              answer: "Cuatrocientas fotos: trescientas noventa y siete llevadas a un mismo aspecto, tres descartadas porque el producto está cortado por el borde. Las nuevas las dejas en la carpeta de entrada y corre la misma cadena.",
              how: "Una cadena de operaciones se aplica a toda la carpeta; el resultado va a una carpeta nueva y los originales no se tocan.",
            },
            {
              request: "Necesito un kit de lanzamiento: banner de 1200×628, cuadrado para redes, historia y portada para el artículo. Un solo estilo, fondo oscuro, producto a la derecha.",
              answer: "Doce archivos en cuatro tamaños, un solo estilo. Tres variantes por tamaño, para que haya de dónde elegir. Fuentes en la carpeta.",
              how: "Las variantes se generan a partir de la descripción, se quedan las que cumplen la composición del brief y se entregan como un solo juego.",
            },
            {
              request: "Aquí está la grabación de un webinar de cuarenta minutos. Necesito un clip de noventa segundos: los mejores momentos, rótulos con los nombres de los ponentes, música por debajo de la voz, y una versión de treinta segundos para historias.",
              answer: "Dos clips, de noventa y de treinta segundos, con seis y tres momentos. Rótulos con nombres, música en su propia pista por debajo de la voz. mp4, renderizado en tu máquina.",
              how: "La grabación se parte en fragmentos con transcripción, se eligen los momentos fuertes, el montaje, los rótulos y el audio se componen y se renderizan en local.",
            },
          ],
        },
        examples: [
          {
            title: "La foto de producto.",
            text: "Recortar, enderezar, corregir el color, enfocar, ajustar al tamaño del marketplace: siempre igual, una carpeta entera de una vez.",
          },
          {
            title: "El fondo.",
            text: "Recorta el sujeto de la foto y ponlo sobre blanco, sobre un color, sobre una escena nueva.",
          },
          {
            title: "Diez versiones de una idea.",
            text: "Describe la pieza que necesitas y elige entre un juego de variantes: un banner, una publicación, una ilustración para un artículo.",
          },
          {
            title: "Una foto con otra luz.",
            text: "Coge una imagen que ya te gusta y pídela con otra luz, en otra estación, con otro ánimo.",
          },
          {
            title: "El clip.",
            text: "Recorta una grabación, ponle títulos y música y renderízala en tu propia máquina, sin subir nada y sin colas. O describe un plano y recibe un clip corto.",
          },
        ],
        hardCases: {
          title: "Los casos difíciles",
          items: [
            {
              title: "Cuatrocientas fotos.",
              text: "Hechas a lo largo de tres años por cuatro personas, sobre cuatro fondos distintos. Se llevan a un mismo aspecto: el mismo encuadre, el mismo blanco, la misma sombra, la misma nitidez, y lo mismo le pasa a cada foto nueva que llega, sin que nadie abra un editor.",
            },
            {
              title: "Una idea en todos los formatos.",
              text: "El banner ancho, la publicación cuadrada, la historia, la página impresa, la miniatura que nadie mira dos veces. Un brief, una idea, y la idea recompuesta para cada tamaño en lugar de recortada: el texto donde le toca a ese tamaño y un juego de versiones entre las que elegir en vez de una sola.",
            },
            {
              title: "La película.",
              text: "Metraje de un móvil y una voz grabada en una cocina. El clip se monta en tu propia máquina: los cortes, los títulos, el rótulo con el nombre del cliente, la música por debajo de la voz, tres versiones de tres duraciones para tres sitios, renderizadas aquí, sin subir nada y sin colas.",
            },
          ],
        },
      },
    },
    getTitle: "Cómo obtenerlo",
    getLede: "Una línea en tu terminal instala el programa.",
    howTitle: "Cómo funciona",
    how: [
      "Un solo agente es toda la conversación. Tú dices lo que necesitas; él decide qué hay que hacer y lo lleva a término — él mismo o con los agentes que encajen.",
      "Puedes sumar a otras personas. Cada una recibe su propio agente, con las capacidades que le des.",
    ],
    unixLabel: "macOS y Linux",
    winLabel: "Windows (PowerShell)",
    copyLabel: "Copiar el comando:",
    copyDone: "Copiado",
    copyError: "No se pudo copiar. Selecciona el comando y cópialo a mano.",
    repositoryLabel: "Repositorio",
    releaseLabel: (version) => `MahBot ${version} — última versión en GitHub`,
  },
};
