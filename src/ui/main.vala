// oxymot — application entry point (feature 012, T002: the OxymotApplication
// navigation shell moved verbatim to application.vala so the UI layer builds
// as the liboxymot-ui static library; this file keeps only int main()).

int main(string[] args) {
    var app = new Oxymot.UI.OxymotApplication();
    return app.run(args);
}
