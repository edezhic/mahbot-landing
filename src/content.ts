export const LANGS = ["en", "ru", "es"] as const;
export type Lang = (typeof LANGS)[number];

/** The page's only conversion point: the exact commands from the product README. */
export const UNIX_INSTALL =
  "curl -fsSL https://raw.githubusercontent.com/edezhic/mahbot/main/install.sh | sh";
export const WINDOWS_INSTALL =
  "irm https://raw.githubusercontent.com/edezhic/mahbot/main/install.ps1 | iex";
export const REPOSITORY = "https://github.com/edezhic/mahbot";
export const RELEASES = "https://github.com/edezhic/mahbot/releases";

export type Block = { title: string; body: string };

type Copy = {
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
  getTitle: string;
  getLede: string;
  unixLabel: string;
  winLabel: string;
  repositoryLabel: string;
  releasesLabel: string;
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
        body: "The routine work gets done without you: the inbox worked through and answered, the weekly reports written and sent, a project kept moving while you are elsewhere — it takes the job and brings you the finished result, not a reminder to do it.",
      },
      {
        title: "Software",
        body: "Give it a job and it runs a development pipeline: the work is broken into tickets, handed to specialised agents, and every result is checked by reviewers and a tester before it counts as done. It keeps going on its own — what comes back is finished work, not a progress report.",
      },
      {
        title: "Documents",
        body: "Contracts, invoices, reports, presentations, spreadsheets, forms: read a file, fill in your own template, edit an existing one, produce a finished document. Word, Excel, PowerPoint and PDF.",
      },
      {
        title: "Media",
        body: "Retouch a photo, build a creative from a brief, lay out a page, cut and assemble a clip — images and video are made and edited for you.",
      },
    ],
    getTitle: "How to get it",
    getLede: "One line in your terminal installs the program.",
    unixLabel: "macOS and Linux",
    winLabel: "Windows (PowerShell)",
    repositoryLabel: "Repository",
    releasesLabel: "Releases",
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
    tagline: "Свои агенты",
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
        body: "Рутинная работа делается без вас: входящие разобраны и отвечены, недельные отчёты написаны и отправлены, проект движется, пока вы заняты другим, — он берёт задачу и приносит готовый результат, а не напоминание сделать её.",
      },
      {
        title: "Софт",
        body: "Дайте ему задачу — и он запускает конвейер разработки: работа разбивается на тикеты, уходит специализированным агентам, а каждый результат проверяют ревьюеры и тестировщик, прежде чем он будет принят. Дальше он идёт сам — на выходе готовая работа, а не отчёт о ходе.",
      },
      {
        title: "Документы",
        body: "Договоры, счета, отчёты, презентации, таблицы, формы: прочитать файл, заполнить свой шаблон, отредактировать существующий, получить готовый документ. Word, Excel, PowerPoint и PDF.",
      },
      {
        title: "Медиа",
        body: "Отретушировать фотографию, собрать креатив по брифу, сверстать страницу, смонтировать ролик — изображения и видео создаются и редактируются за вас.",
      },
    ],
    getTitle: "Как получить",
    getLede: "Одна строка в терминале — и программа установлена.",
    unixLabel: "macOS и Linux",
    winLabel: "Windows (PowerShell)",
    repositoryLabel: "Репозиторий",
    releasesLabel: "Релизы",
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
        body: "El trabajo rutinario se hace sin ti: la bandeja de entrada revisada y contestada, los informes semanales escritos y enviados, un proyecto que sigue avanzando mientras estás en otra cosa — coge el encargo y te trae el resultado terminado, no un recordatorio para que lo hagas.",
      },
      {
        title: "Software",
        body: "Le das un encargo y pone en marcha un proceso de desarrollo: el trabajo se divide en tickets, se reparte entre agentes especializados y revisores y un probador comprueban cada resultado antes de darlo por terminado. Sigue por su cuenta: lo que vuelve es trabajo terminado, no un informe de progreso.",
      },
      {
        title: "Documentos",
        body: "Contratos, facturas, informes, presentaciones, hojas de cálculo, formularios: leer un archivo, rellenar tu propia plantilla, editar uno existente y obtener un documento terminado. Word, Excel, PowerPoint y PDF.",
      },
      {
        title: "Multimedia",
        body: "Retoca una foto, crea una pieza a partir de un brief, maqueta una página, monta un clip: las imágenes y los vídeos se crean y se editan para ti.",
      },
    ],
    getTitle: "Cómo obtenerlo",
    getLede: "Una línea en tu terminal instala el programa.",
    unixLabel: "macOS y Linux",
    winLabel: "Windows (PowerShell)",
    repositoryLabel: "Repositorio",
    releasesLabel: "Versiones",
    footer: "Código abierto bajo MIT OR Apache-2.0.",
  },
};
