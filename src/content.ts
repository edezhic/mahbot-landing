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
  reachTitle: string;
  reach: Block[];
  getTitle: string;
  getLede: string;
  unixLabel: string;
  winLabel: string;
  notes: string[];
  repositoryLabel: string;
  releasesLabel: string;
  footer: string;
};

export const content: Record<Lang, Copy> = {
  en: {
    locale: "en_US",
    languageName: "English",
    title: "MahBot — Ask, and it answers. Ask for the work, and it's done.",
    description:
      "An open-source agentic system that runs on your own computer: engineering work, office documents, design and media. Installed with one command.",
    skip: "Skip to content",
    languagesLabel: "Language",
    eyebrow: "Open source · runs on your computer",
    tagline: "Ask, and it answers. Ask for the work, and it's done.",
    lede: "An agentic system that runs on your own computer. Give it a job — code, a document, an image — and it does the work.",
    cta: "Install MahBot",
    whatTitle: "What it is",
    what: [
      "MahBot is an open-source agentic system that runs on your own computer. One command installs it as a single program, with no configuration files to write by hand.",
      "Its intelligence comes from a model provider you supply: OpenRouter by default, or any OpenAI-compatible endpoint for chat. MahBot is the system around the model, not the model itself.",
      "You work with it through a desktop app, your own Telegram bot and voice (off by default). The three share one state, so a task started in one carries on in another.",
    ],
    doesTitle: "What it does",
    does: [
      {
        title: "Engineering work",
        body: "Give it a job and it breaks the work into tickets, hands them to specialised agents, and has reviewers and a tester check the result before it finishes.",
      },
      {
        title: "Office documents",
        body: "Word, Excel, PowerPoint and PDF: create a document, fill in your own template, edit an existing one, and work on PDF pages — merge, split, rotate, crop, resize, fill forms. Nothing you already have is overwritten.",
      },
      {
        title: "Design and media",
        body: "Images and video: generate them and edit them. These run through OpenRouter and need an OpenRouter key, even when chat goes to your own endpoint.",
      },
    ],
    reachTitle: "How you reach it",
    reach: [
      {
        title: "Desktop app",
        body: "A window on your own machine, with the same state as everything else.",
      },
      {
        title: "Your own Telegram bot",
        body: "You create a bot of your own and connect it after installing. There is no public MahBot bot to message.",
      },
      { title: "Voice", body: "Off by default, like local transcription and spoken replies: switch them on, enrol a wake phrase, then talk." },
    ],
    getTitle: "How to get it",
    getLede: "One command on macOS or Linux, one on Windows PowerShell. Both install the same program.",
    unixLabel: "macOS and Linux",
    winLabel: "Windows (PowerShell)",
    notes: [
      "Installing starts MahBot when the machine boots or you log in, puts the <code>mahbot</code> command on your PATH, and keeps it up to date.",
      "The first run asks for an OpenRouter API key or your own OpenAI-compatible endpoint; the rest of onboarding continues in the assistant.",
      "Needs macOS 14 or newer, Linux with glibc 2.35 or newer, or current Windows.",
      "MahBot is free and open source; the model provider bills for what the assistant uses.",
    ],
    repositoryLabel: "Repository",
    releasesLabel: "Releases",
    footer: "MahBot — agents for everyone. Open source under MIT OR Apache-2.0.",
  },
  ru: {
    locale: "ru_RU",
    languageName: "Русский",
    title: "MahBot: спросишь — подскажет. Попросишь — сделает.",
    description:
      "Открытая агентная система, которая работает на вашем компьютере: инженерные задачи, офисные документы, дизайн и медиа. Ставится одной командой.",
    skip: "Перейти к содержимому",
    languagesLabel: "Язык",
    eyebrow: "Открытый код · работает на вашем компьютере",
    tagline: "Спросишь — подскажет. Попросишь — сделает.",
    lede: "Агентная система, которая работает на вашем компьютере. Дайте задачу — код, документ, изображение — и работа будет сделана.",
    cta: "Установить MahBot",
    whatTitle: "Что это",
    what: [
      "MahBot — открытая агентная система, которая работает на вашем компьютере. Одна команда ставит её как одну программу, без файлов настройки, которые нужно писать руками.",
      "Интеллект ассистента берётся из модели, которую подключаете вы: OpenRouter по умолчанию или любой OpenAI-совместимый эндпоинт для чата. MahBot — система вокруг модели, а не сама модель.",
      "Работать с ним можно через приложение на компьютере, собственного Telegram-бота и голос (по умолчанию выключен). У всех трёх общее состояние: задача, начатая в одном месте, продолжается в другом.",
    ],
    doesTitle: "Что он делает",
    does: [
      {
        title: "Инженерная работа",
        body: "Дайте ему задачу — он разбивает работу на тикеты, передаёт их специализированным агентам, а ревьюеры и тестировщик проверяют результат, прежде чем работа закончится.",
      },
      {
        title: "Офисные документы",
        body: "Word, Excel, PowerPoint и PDF: создать документ, заполнить свой шаблон, отредактировать готовый и работать со страницами PDF — объединять, разделять, поворачивать, обрезать, менять размер, заполнять формы. Ничего существующего не перезаписывается.",
      },
      {
        title: "Дизайн и медиа",
        body: "Изображения и видео: генерировать и редактировать. Это идёт через OpenRouter и требует ключа OpenRouter, даже если чат работает через ваш собственный эндпоинт.",
      },
    ],
    reachTitle: "Как до него добраться",
    reach: [
      {
        title: "Приложение на компьютере",
        body: "Окно на вашей машине с тем же состоянием, что и везде.",
      },
      {
        title: "Свой Telegram-бот",
        body: "Вы создаёте своего бота и подключаете его после установки. Публичного бота MahBot, которому можно написать, нет.",
      },
      {
        title: "Голос",
        body: "По умолчанию выключен вместе с локальным распознаванием и озвучкой ответов: включите их, запишите фразу активации — и говорите.",
      },
    ],
    getTitle: "Как получить",
    getLede: "Одна команда для macOS и Linux, одна для Windows PowerShell. Обе ставят одну и ту же программу.",
    unixLabel: "macOS и Linux",
    winLabel: "Windows (PowerShell)",
    notes: [
      "Установка добавляет MahBot в автозапуск при загрузке системы или входе в систему, кладёт команду <code>mahbot</code> в PATH, а дальше он обновляется сам.",
      "При первом запуске он попросит ключ OpenRouter или ваш OpenAI-совместимый эндпоинт; остальную настройку ведёт ассистент.",
      "Нужны macOS 14 или новее, Linux с glibc 2.35 или новее либо актуальная Windows.",
      "MahBot бесплатен и открыт; провайдер модели выставляет счёт за то, что использует ассистент.",
    ],
    repositoryLabel: "Репозиторий",
    releasesLabel: "Релизы",
    footer: "MahBot — агенты для всех. Открытый код под MIT OR Apache-2.0.",
  },
  es: {
    locale: "es_LA",
    languageName: "Español",
    title: "MahBot — Pregunta y te aconseja. Pídelo y lo hace.",
    description:
      "Sistema agéntico de código abierto que se ejecuta en tu propia computadora: software, documentos ofimáticos, diseño y multimedia. Se instala con un comando.",
    skip: "Ir al contenido",
    languagesLabel: "Idioma",
    eyebrow: "Código abierto · se ejecuta en tu computadora",
    tagline: "Pregunta y te aconseja. Pídelo y lo hace.",
    lede: "Un sistema agéntico que se ejecuta en tu propia computadora. Dale un encargo —código, un documento, una imagen— y lo hace.",
    cta: "Instalar MahBot",
    whatTitle: "Qué es",
    what: [
      "MahBot es un sistema agéntico de código abierto que se ejecuta en tu propia computadora. Un solo comando lo instala como un único programa, sin archivos de configuración que escribir a mano.",
      "La inteligencia del asistente viene de un proveedor de modelos que aportas tú: OpenRouter por defecto, o cualquier endpoint compatible con OpenAI para el chat. MahBot es el sistema alrededor del modelo, no el modelo.",
      "Trabajas con él desde una aplicación de escritorio, tu propio bot de Telegram y la voz (desactivada por defecto). Los tres comparten un mismo estado: una tarea empezada en uno continúa en otro.",
    ],
    doesTitle: "Qué hace",
    does: [
      {
        title: "Desarrollo de software",
        body: "Le das un encargo y divide el trabajo en tickets, los reparte entre agentes especializados y hace que revisores y un probador comprueben el resultado antes de darlo por terminado.",
      },
      {
        title: "Documentos ofimáticos",
        body: "Word, Excel, PowerPoint y PDF: crear un documento, rellenar tu propia plantilla, editar uno existente y trabajar con las páginas de un PDF (unir, dividir, girar, recortar, cambiar el tamaño y rellenar formularios). Nada de lo que ya tienes se sobrescribe.",
      },
      {
        title: "Diseño y multimedia",
        body: "Imágenes y video: generarlos y editarlos. Esto pasa por OpenRouter y necesita una clave de OpenRouter, incluso cuando el chat usa tu propio endpoint.",
      },
    ],
    reachTitle: "Cómo llegar a él",
    reach: [
      {
        title: "Aplicación de escritorio",
        body: "Una ventana en tu propia máquina, con el mismo estado que todo lo demás.",
      },
      {
        title: "Tu propio bot de Telegram",
        body: "Creas un bot tuyo y lo conectas después de instalar. No hay un bot público de MahBot al que escribir.",
      },
      {
        title: "Voz",
        body: "Desactivada por defecto, igual que la transcripción local y las respuestas habladas: actívalas, registra una frase de activación y habla.",
      },
    ],
    getTitle: "Cómo obtenerlo",
    getLede: "Un comando para macOS y Linux, otro para Windows PowerShell. Los dos instalan el mismo programa.",
    unixLabel: "macOS y Linux",
    winLabel: "Windows (PowerShell)",
    notes: [
      "Al instalarse, MahBot arranca cuando la máquina se enciende o cuando inicias sesión, pone el comando <code>mahbot</code> en el PATH y se mantiene actualizado.",
      "El primer arranque pide una clave de OpenRouter o tu propio endpoint compatible con OpenAI; el resto de la puesta en marcha ocurre en el asistente.",
      "Requiere macOS 14 o posterior, Linux con glibc 2.35 o posterior, o Windows actual.",
      "MahBot es gratis y de código abierto; el proveedor del modelo cobra por lo que usa el asistente.",
    ],
    repositoryLabel: "Repositorio",
    releasesLabel: "Versiones",
    footer: "MahBot — agentes para todos. Código abierto bajo MIT OR Apache-2.0.",
  },
};
