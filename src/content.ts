export const LANGS = ["en", "ru", "es"] as const;
export type Lang = (typeof LANGS)[number];

/** The page's only conversion point: the exact commands from the product README. */
export const UNIX_INSTALL =
  "curl -fsSL https://raw.githubusercontent.com/edezhic/mahbot/main/install.sh | sh";
export const WINDOWS_INSTALL =
  "irm https://raw.githubusercontent.com/edezhic/mahbot/main/install.ps1 | iex";
/** The product's repository: the footer's way in, and the releases the footer's version comes from. */
export const REPOSITORY_SLUG = "edezhic/mahbot";
export const REPOSITORY = `https://github.com/${REPOSITORY_SLUG}`;

/** The four capabilities, one page each, at the same Latin slug in every language. */
export const PAGES = ["automations", "software", "documents", "media"] as const;
export type Page = (typeof PAGES)[number];

/** A capability card: its body, and the link at its foot that leads to its page. */
export type Block = { title: string; body: string; page: Page; more: string; moreLabel: string };

/** A worked example: a short heading and what it produces. */
type Example = { title: string; text: string };

type PageCopy = {
  /** The tab title and the preview title: longer than the heading. */
  title: string;
  description: string;
  /** The page's one top-level heading. */
  heading: string;
  intro: string;
  examples: Example[];
  integrations?: { title: string; text: string };
};

export type Copy = {
  locale: string;
  languageName: string;
  title: string;
  description: string;
  skip: string;
  languagesLabel: string;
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
  unixLabel: string;
  winLabel: string;
  repositoryLabel: string;
  /** The footer version's accessible name: the visible text is the version alone, which says little. */
  releaseLabel: (version: string) => string;
  footer: string;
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
      },
      software: {
        title: "MahBot — software",
        description:
          "A development pipeline in your own folder: tickets, specialised agents, reviewers and a tester — finished work comes back, not a progress report.",
        heading: "Software",
        intro:
          "Hand it a job the way you would hand it to a team — a website, a script that saves an hour a week, a fix in something that already exists. It breaks the work into tickets, gives them to specialised agents, and every result is checked before it counts as done.",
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
      },
      documents: {
        title: "MahBot — documents",
        description:
          "Contracts, invoices, reports, presentations, spreadsheets and forms — read, filled in, edited and produced as finished files.",
        heading: "Documents",
        intro:
          "The documents your work is made of: contracts and invoices, reports and presentations, spreadsheets and forms. MahBot reads them, fills in your own template, edits what already exists and produces a finished file.",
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
      },
      media: {
        title: "MahBot — media",
        description:
          "Photos cleaned up, backgrounds cut out, creatives made from a brief, clips cut and assembled — images and video made and edited for you.",
        heading: "Media",
        intro:
          "Product shots, posts, creatives, clips. MahBot retouches and resizes what you already have, makes new images from a description, and assembles video.",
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
      },
    },
    getTitle: "How to get it",
    getLede: "One line in your terminal installs the program.",
    unixLabel: "macOS and Linux",
    winLabel: "Windows (PowerShell)",
    repositoryLabel: "Repository",
    releaseLabel: (version) => `MahBot ${version} — latest release on GitHub`,
    footer: "Open source under MIT OR Apache-2.0.",
  },
  ru: {
    locale: "ru_RU",
    languageName: "Русский",
    title: "MahBot — ваша команда цифровых сотрудников",
    description:
      "Открытая агентная система, которая работает на вашем компьютере: автоматизации, софт, документы и медиа. Ставится одной командой.",
    skip: "Перейти к содержимому",
    languagesLabel: "Язык",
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
      },
      software: {
        title: "MahBot — софт",
        description:
          "Конвейер разработки в вашей папке: тикеты, специализированные агенты, ревьюеры и тестировщик — на выходе готовая работа, а не отчёт о ходе.",
        heading: "Софт",
        intro:
          "Отдайте ему задачу так, как отдали бы команде: сайт, скрипт, который экономит час в неделю, исправление в том, что уже работает. Он разбивает работу на тикеты, передаёт их специализированным агентам, и каждый результат проверяется, прежде чем считается готовым.",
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
      },
      documents: {
        title: "MahBot — документы",
        description:
          "Договоры, счета, отчёты, презентации, таблицы и формы — прочитать, заполнить, отредактировать и получить готовым файлом.",
        heading: "Документы",
        intro:
          "Документы, из которых состоит работа: договоры и счета, отчёты и презентации, таблицы и формы. MahBot читает их, заполняет ваш собственный шаблон, правит то, что уже есть, и отдаёт готовый файл.",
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
      },
      media: {
        title: "MahBot — медиа",
        description:
          "Фотографии в порядок, фон вырезан, креатив по брифу, ролик смонтирован — изображения и видео создаются и редактируются за вас.",
        heading: "Медиа",
        intro:
          "Фотографии товара, посты, креативы, ролики. MahBot ретуширует и меняет размер того, что уже есть, создаёт новые изображения по описанию и монтирует видео.",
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
      },
    },
    getTitle: "Как получить",
    getLede: "Одна строка в терминале — и программа установлена.",
    unixLabel: "macOS и Linux",
    winLabel: "Windows (PowerShell)",
    repositoryLabel: "Репозиторий",
    releaseLabel: (version) => `MahBot ${version} — последний релиз на GitHub`,
    footer: "Открытый код под MIT OR Apache-2.0.",
  },
  es: {
    locale: "es_ES",
    languageName: "Español",
    title: "MahBot — tu propio equipo de empleados digitales",
    description:
      "Sistema agéntico de código abierto que se ejecuta en tu propio ordenador: automatizaciones, software, documentos y multimedia. Se instala con un comando.",
    skip: "Ir al contenido",
    languagesLabel: "Idioma",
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
      },
      software: {
        title: "MahBot — software",
        description:
          "Un proceso de desarrollo en tu propia carpeta: tickets, agentes especializados, revisores y un probador; vuelve trabajo terminado, no un informe de progreso.",
        heading: "Software",
        intro:
          "Dale un encargo como se lo darías a un equipo: una web, un script que te ahorra una hora a la semana, un arreglo en algo que ya existe. Divide el trabajo en tickets, se los reparte a agentes especializados y cada resultado se comprueba antes de darlo por terminado.",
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
      },
      documents: {
        title: "MahBot — documentos",
        description:
          "Contratos, facturas, informes, presentaciones, hojas de cálculo y formularios: leer, rellenar, editar y obtener un archivo terminado.",
        heading: "Documentos",
        intro:
          "Los documentos de los que está hecho tu trabajo: contratos y facturas, informes y presentaciones, hojas de cálculo y formularios. MahBot los lee, rellena tu propia plantilla, edita lo que ya existe y entrega un archivo terminado.",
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
      },
      media: {
        title: "MahBot — multimedia",
        description:
          "Fotos retocadas, fondos recortados, piezas creadas a partir de un brief, clips montados: imágenes y vídeo creados y editados para ti.",
        heading: "Multimedia",
        intro:
          "Fotos de producto, publicaciones, piezas, clips. MahBot retoca y cambia de tamaño lo que ya tienes, crea imágenes nuevas a partir de una descripción y monta vídeo.",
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
      },
    },
    getTitle: "Cómo obtenerlo",
    getLede: "Una línea en tu terminal instala el programa.",
    unixLabel: "macOS y Linux",
    winLabel: "Windows (PowerShell)",
    repositoryLabel: "Repositorio",
    releaseLabel: (version) => `MahBot ${version} — última versión en GitHub`,
    footer: "Código abierto bajo MIT OR Apache-2.0.",
  },
};
