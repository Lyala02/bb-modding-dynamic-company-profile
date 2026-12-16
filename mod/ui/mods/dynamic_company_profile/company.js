/* ES5 and native button signatures, following the tested DCD UI conventions. */
"use strict";
var CompanyProfileScreen = function () {
    this.mSQHandle = null; this.mContainer = null; this.mBody = null;
    this.mData = null; this.mTab = "overview"; this.mKind = "all";
    this.mPage = 0; this.mRequest = 0; this.mOpenToken = 0; this.mVisible = false;
    this.mCompanyFilter = "active"; this.mCompanyPage = 0; this.mCompanyReport = 0;
    this.mDetail = null; this.mPendingDetail = null; this.mDetailSerial = 0; this.mCompanyEscape = false;
};
(function () {
    var originalWorldHide = WorldScreen.prototype.hide;
    WorldScreen.prototype.hide = function (immediately) {
        this.mDCPRestoreSerial = (this.mDCPRestoreSerial || 0) + 1;
        return originalWorldHide.call(this, immediately);
    };
    WorldScreen.prototype.DCP_restoreAfterCompany = function () {
        var self = this, serial = (this.mDCPRestoreSerial || 0) + 1;
        this.mDCPRestoreSerial = serial;
        $.when(this.mTopBarContainer.velocity("finish", true).promise(),
            this.mActiveContractPanelContainer.velocity("finish", true).promise()).done(function () {
            if (self.mDCPRestoreSerial !== serial) return;
            self.mTopBarContainer.removeClass("display-none").addClass("display-block");
            self.mActiveContractPanelContainer.removeClass("display-none").addClass("display-block");
            self.show(true);
        });
    };
    function text(parent, tag, value, cls) {
        return $("<" + tag + "/>").addClass(cls || "").text(String(value)).appendTo(parent);
    }
    function button(parent, label, callback, cls, size) {
        var slot = $("<div class='dcp-button-slot'/>").appendTo(parent);
        var b = slot.createTextButton(label, callback, "dcp-button " + (cls || ""), size || 3);
        if (cls === "dcp-close") slot.addClass("dcp-close-slot");
        b.attr({role: "button", tabindex: "0"}).on("keydown.dcp", function (e) {
            if (e.which === 13 || e.which === 32) { e.preventDefault(); b.trigger("click"); }
        });
        return b;
    }
    function literal(value) {
        return String(value).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\[/g, "&#91;").replace(/\]/g, "&#93;");
    }
    function recordFilters(parent, label, choices, selected, change) {
        var group = $("<div class='dcp-record-filters' role='group'/>").attr("aria-label", label).appendTo(parent);
        choices.forEach(function (pair) {
            var control = button(group, pair[1], function () { if (pair[0] !== selected) change(pair[0]); }, "dcp-record-filter", 2);
            control.attr({"data-filter": pair[0], "aria-pressed": String(pair[0] === selected)});
        });
    }
    function tip(element, title, lines) {
        var rows = [{id: 1, type: "title", text: literal(title)}];
        (lines || []).forEach(function (line) {
            if (!line || !line.Text) return;
            rows.push({id: rows.length + 1, type: line.Icon ? "text" : "description", icon: line.Icon || undefined, text: literal(line.Text)});
        });
        element.addClass("dcp-tooltip").attr({tabindex: "0", "aria-label": String(title)}).bindTooltip({contentType: "verbatim", tooltip: rows});
        element.on("focus.dcp-tip", function () {
            if (element.data("dcp-quiet-focus")) { element.removeData("dcp-quiet-focus"); element.trigger("hide-tooltip"); return; }
            element.trigger("mouseenter");
        }).on("blur.dcp-tip", function () { element.removeData("dcp-quiet-focus"); element.trigger("mouseleave"); });
        return element;
    }
    function focusQuiet(element) { element.data("dcp-quiet-focus", true).trigger("hide-tooltip").focus(); }
    function clearTips(parent) { if (parent) parent.find(".dcp-tooltip").trigger("hide-tooltip").unbindTooltip(); }
    function destroyScroll(parent) {
        if (parent) parent.find(".dcp-native-list").each(function () {
            var list = $(this); list.off(".dcp-scroll");
            if (list.hasClass("aciScrollBar")) { list.aciScrollBar("vertical").off(".dcp-scroll"); list.destroyList(); }
        });
    }
    function dialogHeight(dialog, body, content, viewportShare, unitCap) {
        var unit = parseFloat($(document.documentElement).css('font-size')) || 10;
        var height = 0;
        content.children().each(function () { height += $(this).outerHeight(true); });
        var bottom = parseFloat(body.css('bottom'));
        if (!isFinite(bottom)) bottom = 3 * unit;
        var frame = (parseFloat(body.css('top')) || 0) + bottom +
            (parseFloat(body.css('padding-top')) || 0) + (parseFloat(body.css('padding-bottom')) || 0);
        dialog.css('height', Math.min(window.innerHeight * viewportShare, unitCap * unit, Math.ceil(height + frame)));
    }
    function updateScroll(parent) {
        if (!parent) return;
        parent.find('.dcp-dialog').add(parent.closest('.dcp-dialog')).not('.dcp-company-popup').each(function () {
            var dialog = $(this), body = dialog.find('.dcp-body').first();
            if (!body.find('.dcp-company-sheet').length) { dialog.css('height', ''); return; }
            dialogHeight(dialog, body, body.find('.scroll-container').first(), .94, 72);
        });
        parent.find('.dcp-chronicle-scroll').each(function () {
            var host = $(this), end = 0;
            host.css({height: '', flex: ''});
            // Expanded accounts need the whole viewport, even after a short row.
            if (host.find('.dcp-entry-head[aria-expanded="true"]').length) return;
            var room = host.height(), viewport = host.find(".dcp-native-list").aciScrollBar("container");
            var start = host[0].getBoundingClientRect().top - viewport.scrollTop();
            host.find('.dcp-entry').each(function () {
                var bottom = this.getBoundingClientRect().bottom - start;
                if (bottom <= room + .5) end = bottom;
            });
            if (end > 0 && end < room) host.css({height: end, flex: '0 0 auto'});
        });
        parent.find('.dcp-company-popup').each(function () {
            var popup = $(this), body = popup.find('.dcp-body').first();
            dialogHeight(popup, body, popup.find('.scroll-container').first(), .86, 68);
        });
        parent.find('.dcp-dialog').add(parent.closest('.dcp-dialog')).each(function () {
            var dialog = $(this), frame = dialog.children('.dcp-native-frame');
            if (!frame.length) {
                frame = $("<div class='dcp-native-frame' aria-hidden='true' />").prependTo(dialog);
                for (var i = 0; i < 9; ++i) $("<div class='dcp-native-frame-piece'><img alt='' /></div>").appendTo(frame)
                    .find('img').attr('src', Path.GFX + 'ui/skin/dialog_background_01.png');
            }
            var unit = parseFloat($(document.documentElement).css('font-size')) || 10;
            var widths = [3.2 * unit, Math.max(1, dialog.width() - 6.4 * unit), 3.2 * unit];
            var heights = [12.8 * unit, Math.max(1, dialog.height() - 19.2 * unit), 6.4 * unit];
            var sourceX = [0, 32, 992], sourceY = [0, 128, 704], sourceW = [32, 960, 32], sourceH = [128, 576, 64];
            var top = 0;
            for (var row = 0; row < 3; ++row) {
                var left = 0;
                for (var column = 0; column < 3; ++column) {
                    var piece = frame.children().eq(row * 3 + column), sx = widths[column] / sourceW[column], sy = heights[row] / sourceH[row];
                    piece.css({left: left, top: top, width: widths[column], height: heights[row]});
                    piece.find('img').css({left: -sourceX[column] * sx, top: -sourceY[row] * sy, width: 1024 * sx, height: 768 * sy});
                    left += widths[column];
                }
                top += heights[row];
            }
        });
        parent.find('.dcp-native-list').each(function () {
            var list = $(this);
            if (list.closest('.dcp-companies-view').length) {
                var gutter = parseFloat(list.aciScrollBar('vertical').css('width')) || 0;
                list.findListScrollContainer().css('width', Math.max(1, list.width() - gutter));
            }
            list.trigger('update', true);
        });
    }
    function scrollView(parent) {
        var list = parent && parent.find(".dcp-native-list").first();
        return list && list.length ? list.aciScrollBar("container") : parent;
    }
    function nativeScroll(parent, cls) {
        var host = $("<div class='dcp-native-scroll-host'/>").addClass(cls || "").appendTo(parent);
        var list = host.createList(14, "dcp-native-list", true);
        // Reading belongs only to this focused viewport. Descendant help can
        // consume the key first; native navigation and modifiers keep ownership.
        list.on("keydown.dcp-scroll", function (event) {
            var key = event.which, focus = document.activeElement;
            if (event.isDefaultPrevented() || event.ctrlKey || event.altKey || event.metaKey || event.shiftKey ||
                [33, 34, 35, 36].indexOf(key) < 0 || !list.is(":visible") ||
                (focus !== list[0] && !$.contains(list[0], focus))) return;
            var viewport = list.aciScrollBar("container"), height = viewport[0].clientHeight;
            if (viewport[0].scrollHeight <= height + 1) return;
            var top = key === 35 ? viewport[0].scrollHeight : key === 36 ? 0 : viewport.scrollTop() + (key === 34 ? height : -height);
            list.trigger("scroll", {top: Math.max(0, top)});
            event.preventDefault(); event.stopPropagation();
        });
        // Normalize wheel notches while retaining native track/thumb scrolling.
        list.add(list.aciScrollBar("vertical")).off("mousewheel.aciScrollBar").on("mousewheel.dcp-scroll", function (event, delta) {
            var movement, viewport = list.aciScrollBar("container");
            if (delta && typeof delta === "object") movement = -delta.delta * list.aciScrollBar("options").delta;
            else {
                var input = event.originalEvent || event;
                if (typeof delta !== "number") delta = input.wheelDelta || -input.detail || 0;
                movement = -Math.max(-1, Math.min(1, delta)) * (parseFloat(parent.css("font-size")) || 14) * 2;
            }
            if (isFinite(movement) && movement !== 0) list.trigger("scroll", {top: Math.max(0, viewport.scrollTop() + movement)});
            event.preventDefault(); event.stopPropagation(); return false;
        });
        return {Host: host, List: list, Content: list.findListScrollContainer()};
    }
    function image(parent, icon, cls) { return $("<img alt=''/>").addClass(cls || "").attr("src", Path.GFX + icon).appendTo(parent); }
    function iconButton(parent, label, icon, callback, cls) {
        var b = button(parent, "", callback, "dcp-icon-button " + (cls || ""));
        b.parent().addClass("dcp-icon-slot");
        image(b, "ui/icons/" + icon + ".png", "dcp-button-icon");
        return tip(b, label);
    }
    function fact(parent, icon, value, label, detail, cls) {
        var box = $("<div class='dcp-stat'/>").addClass(cls || "").appendTo(parent);
        image(box, "ui/icons/" + icon + ".png");
        var copy = $("<div class='dcp-stat-copy'/>").appendTo(box);
        text(copy, "span", value, "dcp-value"); text(copy, "div", label, "dcp-stat-label");
        return tip(box, label, [{Text: detail || label}]);
    }
    function viewState(parent, title, detail, cls) {
        var state = $("<div class='dcp-view-message'/>").addClass(cls || "").appendTo(parent);
        var copy = $("<div class='dcp-view-message-copy'/>").appendTo(state);
        text(copy, "p", title, "dcp-empty dcp-view-message-title");
        if (detail) text(copy, "p", detail, "dcp-muted");
        return state;
    }
    function restorePageFocus(owner, direction, previous, next) {
        // The current request's callback owns this temporary focus anchor.
        // A late reply must never pull focus back from another control.
        if (!direction || document.activeElement !== owner.mBody[0]) return;
        var first = direction === "next" ? next : previous, other = direction === "next" ? previous : next;
        if (first.isEnabled() && first.is(":visible")) first.focus();
        else if (other.isEnabled() && other.is(":visible")) other.focus();
        else focusQuiet(owner.mBody.find(".dcp-record-filter[aria-pressed='true']"));
    }
    function account(value) {
        return String(value || "").replace(/^Result: (\w+)\. Company casualties: (\d+)\.$/, function (_, result, count) {
            var opening = {victory: "The company won", defeat: "The company was defeated", retreat: "The company withdrew", withdrawal: "The company withdrew"}[result] || "The battle ended in " + result;
            return opening + (Number(count) === 0 ? "; no brothers fell." : "; " + count + (Number(count) === 1 ? " brother fell." : " brothers fell."));
        }).replace(/^Contract (\w+)\. Crowns received: (\d+)\.$/, function (_, result, amount) {
            return "The contract was " + result + "." + (Number(amount) > 0 ? " The company received " + amount + " crowns." : " No crowns were received.");
        });
    }
    function recordTitle(row) {
        var title = String(row.Title || ""), match = /^(?:Result:|Contract) (\w+)\./.exec(row.Text || "");
        if (/^Entry(?: \d+)?$/.test(title) || !title || title === "Account") title = {battles: "Battle", contracts: "Contract", people: "Brother", stories: "A captain's account"}[row.Kind] || "Account";
        if (row.Text === "The company accepted this contract." || row.Text === "Contract accepted.") return "Accepted · " + title;
        if (match && title.toLowerCase().indexOf(match[1].toLowerCase() + " ") === 0) return title;
        return match ? match[1].charAt(0).toUpperCase() + match[1].slice(1) + " · " + title : title;
    }
    function recordLine(parent, day, title, detail, cls) {
        var row = $("<div class='dcp-record-line'/>").addClass(cls || "").appendTo(parent);
        text(row, "span", "Day " + day, "dcp-record-day"); text(row, "span", title, "dcp-record-title");
        return tip(row, title, [{Text: "Day " + day}, {Text: account(detail)}]);
    }
    function number(value) { return typeof value === "number" && isFinite(value) && value >= 0 && Math.floor(value) === value; }
    function captainLabel(status) {
        return {present: "With the company", dead: "Dead", escaped: "Escaped, whereabouts unknown", unknown: "Whereabouts unknown", departed: "Left when the company ended"}[status] || status;
    }
    function provenanceLabel(kind) {
        return {authored: "Charter account", observed: "Seen", reported: "Reported"}[kind] || kind;
    }
    function renderCaptain(body, row, profile, reportDay) {
        var cap = row.Captain;
        if (!cap || !number(cap.PersonUID) || typeof cap.Name !== "string" || typeof cap.Style !== "string") return;
        var block = $("<div class='dcp-captain'/>").appendTo(body), head = $("<div class='dcp-captain-head'/>").appendTo(block);
        image(head, "ui/icons/asset_brothers.png"); text(head, "span", "Captain", "dcp-captain-label"); text(head, "span", cap.Name, "dcp-captain-name");
        text(head, "span", {present: "Present", dead: "Dead", escaped: "Escaped", unknown: "Missing", departed: "Departed"}[cap.Status] || "Unknown", "dcp-captain-status");
        var state = image(head, "ui/icons/" + (cap.Status === "present" ? "vision" : cap.Status === "dead" ? "obituary" : "unknown_traits") + ".png", "dcp-captain-state");
        tip(state, captainLabel(cap.Status), [{Text: "Day " + cap.Day + " · " + provenanceLabel(cap.Provenance)}]);
        tip(head, cap.Name, [{Text: captainLabel(cap.Status) + " · " + provenanceLabel(cap.Provenance) + " · day " + cap.Day}, {Text: profile && profile.CaptainIntro}, {Text: profile && profile.CaptainVoice}]);
        var lines = profile && Array.isArray(profile.HistoryLines) ? profile.HistoryLines : (Array.isArray(row.History) ? row.History : []);
        if (!lines.length) return;
        var history = $("<div class='dcp-captain-history'/>").appendTo(body), fateShown = false, newsShown = false;
        lines.slice(0, 6).forEach(function (entry) {
            if (!entry || !number(entry.Day)) return;
            var work = {watch: "Watch", escort: "Escort", patrol: "Patrol", beast: "Beast hunt", undead: "Undead hunt", siege: "Siege"};
            var result = {appointed: "Appointed", succeeded: "New captain", success: "Completed", setback: "Setback", dead: "Fell", escaped: "Escaped", unknown: "Missing", started: "Rebuilding", returned_to_work: "Returned", destroyed: "Destroyed", disbanded: "Disbanded"};
            var title = (entry.Work ? (work[entry.Work] || entry.Work) + " · " : "") + (result[entry.Result] || "Account");
            if (entry.Result === "destroyed" || entry.Result === "disbanded") {
                title = entry.Result === "destroyed" ? "Company destroyed" : "Company disbanded";
                if (entry.Result === row.Status && entry.Day === row.FateDay) fateShown = true;
            } else if (entry.Name && entry.Kind !== "work") {
                var deed = {appointed: "took command", succeeded: "took command", dead: "fell", escaped: "escaped", unknown: "went missing", started: "began rebuilding", returned_to_work: "returned to the field"}[entry.Result];
                title = entry.Name + (deed ? " " + deed : " · " + (result[entry.Result] || "Account"));
            }
            var detail = provenanceLabel(entry.Provenance) + (entry.PreviousName ? " · After " + entry.PreviousName : "") + (entry.Text ? ". " + entry.Text : "");
            if (entry.Result === row.Status && entry.Day === row.FateDay && row.PlayerCredit) detail += ". Defeated by your company.";
            var sameNews = profile && typeof profile.News === "string" && number(reportDay) && profile.NewsDay <= reportDay && profile.NewsDay === entry.Day && row.News && row.News.Day === entry.Day;
            var sameWork = sameNews && entry.Kind === "work" && entry.Provenance === "reported" && entry.Work === row.News.Work &&
                ((row.News.Kind === 1 && entry.Result === "success") || (row.News.Kind === 2 && entry.Result === "setback"));
            if (sameWork || (sameNews && entry.Result === row.Status && entry.Day === row.FateDay && row.News.Kind === 3)) {
                detail += "\n" + profile.News;
                newsShown = true;
            }
            recordLine(history, entry.Day, title, detail, "dcp-history-line");
        });
        return {Fate: fateShown, News: newsShown};
    }
    function focusName(id) {
        var names = {undead_hunters: "Undead hunters", beast_slayers: "Beast slayers", greenskin_fighters: "Greenskin fighters", caravan_guards: "Caravan guards", border_wardens: "Border wardens", siege_veterans: "Siege veterans", pathfinders: "Pathfinders", disciplined_generalists: "Disciplined generalists"};
        return Object.prototype.hasOwnProperty.call(names, id) ? names[id] : String(id).replace(/_/g, " ");
    }
    function safeIcon(icon) { return typeof icon === "string" && /^ui\/[a-z0-9_/]+\.png$/.test(icon) && icon.indexOf("..") < 0; }
    var p = CompanyProfileScreen.prototype;
    p.isConnected = function () { return this.mSQHandle !== null; };
    p.getModule = function () { return null; };
    p.getModules = function () { return []; };
    p.onConnection = function (handle) {
        if (this.mContainer) this.onDisconnection();
        this.mSQHandle = handle;
        this.mContainer = $("<div class='dcp-overlay'/>").hide().appendTo($(".root-screen"));
        var dialog = $("<div class='dcp-dialog' role='dialog' aria-modal='true' aria-label='Company Profile'/>").appendTo(this.mContainer);
        this.mDialog = dialog;
        var heading = $("<div class='dcp-heading'/>").appendTo(dialog), self = this;
        this.mContainer.on("keyup.dcp-company-detail", function (event) {
            if (self.mCompanyEscape && event.which === 27) { event.preventDefault(); event.stopImmediatePropagation(); self.mCompanyEscape = false; }
        }).on("focusin.dcp-company-detail", function (event) {
            if (self.detailCurrent() && !$.contains(self.mDetail.Layer[0], event.target)) self.mDetail.Close.focus();
        }).on("mousedown.dcp-focus", function () {
            self.mContainer.addClass("dcp-pointer-input");
        });
        // Capture runs before the popup handles Tab and stops propagation.
        this.mKeyboardFocusListener = function () {
            if (self.mVisible) self.mContainer.removeClass("dcp-pointer-input");
        };
        document.addEventListener("keydown", this.mKeyboardFocusListener, true);
        this.mTitle = text(heading, "div", "Company", "dcp-title");
        iconButton(heading, "Close", "cancel", function () { self.close(); }, "dcp-close");
        this.mTabs = $("<div class='dcp-tabs' role='tablist'/>").appendTo(dialog);
        [["overview", "Company", "asset_brothers"], ["chronicle", "Chronicle", "papers"], ["companies", "Companies", "relations"]].forEach(function (tab) {
            iconButton(self.mTabs, tab[1], tab[2], function () { self.mTab = tab[0]; self.render(); }, "dcp-tab-" + tab[0]).attr("role", "tab");
        });
        this.mBody = $("<div class='dcp-body'/>").appendTo(dialog);
        $(window).on("resize.dcp-scroll", function () { if (self.mVisible) updateScroll(self.mContainer); });

    };
    p.onDisconnection = function () {
        this.discardCompanyDetail(false); this.mCompanyEscape = false;
        this.mRequest++; this.mVisible = false; this.mData = null; this.mSQHandle = null;
        $(window).off("resize.dcp-scroll");
        document.removeEventListener("keydown", this.mKeyboardFocusListener, true);
        this.mKeyboardFocusListener = null;
        if (this.mContainer) { clearTips(this.mContainer); destroyScroll(this.mContainer); this.mContainer.remove(); }
        this.mContainer = null; this.mBody = null;
    };
    p.show = function (data) {
        this.closeCompanyDetail(false); this.mCompanyEscape = false;
        this.mRequest++;
        if (!this.mContainer || !data || !data.Summary || !number(data.OpenToken) || !number(data.Summary.Epoch)) return;
        this.mData = data.Summary; this.mOpenToken = data.OpenToken;
        this.mKind = "all"; this.mPage = 0; this.mVisible = true;
        this.mCompanyFilter = "active"; this.mCompanyPage = 0; this.mCompanyReport = 0; this.mProspects = false;
        this.mContainer.addClass("dcp-pointer-input").show(); this.render();
    };
    p.hide = function () {
        this.closeCompanyDetail(false);
        this.mCompanyEscape = false;
        this.mRequest++;
        this.mVisible = false;
        this.mData = null;
        if (!this.mContainer) return;
        this.mContainer.find(".dcp-tooltip").trigger("hide-tooltip");
        destroyScroll(this.mContainer);
        this.mContainer.hide();
    };
    p.close = function () { if (this.mVisible && this.mSQHandle !== null) SQ.call(this.mSQHandle, "onClose", {Epoch: this.mData.Epoch, OpenToken: this.mOpenToken}); };
    p.render = function (focusSelector, pageFocus, recordID) {
        this.closeCompanyDetail(false);
        if (!this.mVisible || !this.mData) return;
        var scroll = focusSelector ? scrollView(this.mBody).scrollTop() : 0;
        this.mRequest++; clearTips(this.mBody); destroyScroll(this.mBody); this.mBody.empty().removeClass("dcp-has-pages dcp-companies-view"); this.mBody.scrollTop(0);
        if (pageFocus || recordID) this.mBody.attr("tabindex", "-1").focus();
        this.mTabs.find("[role=tab]").removeClass("is-active").attr("aria-selected", "false");
        this.mTabs.find(".dcp-tab-" + this.mTab).addClass("is-active").attr("aria-selected", "true");
        this.mTitle.text(({overview: "Company", chronicle: "Chronicle", companies: "Companies", honours: "Honours", character: "Company traits"})[this.mTab] || "Chronicle");
        if (this.mTab === "overview") this.overview(nativeScroll(this.mBody).Content);
        else if (this.mTab === "honours") this.honours(nativeScroll(this.mBody).Content);
        else if (this.mTab === "companies") this.companies(pageFocus);
        else if (this.mTab === "character") this.character(nativeScroll(this.mBody).Content);
        else this.chronicle(pageFocus, recordID);
        updateScroll(this.mBody);
        if (focusSelector) focusQuiet(this.mBody.find(focusSelector).first());
        if (!recordID) scrollView(this.mBody).scrollTop(scroll).trigger("scroll");
    };
    p.detailCurrent = function () {
        var d = this.mDetail;
        if (!d || !this.mVisible || this.mTab !== "companies") return false;
        if (this.mData !== d.Data || this.mData.Epoch !== d.Epoch) return false;
        if (this.mOpenToken !== d.Token || this.mRequest !== d.Request) return false;
        if (this.mSQHandle !== d.Handle || this.mCompanyReport !== d.Report) return false;
        return $.contains(this.mBody[0], d.Origin[0]);
    };
    p.closeCompanyDetail = function (restoreFocus) {
        var d = this.mDetail || this.mPendingDetail;
        this.discardCompanyDetail(restoreFocus);
        if (d && this.mSQHandle === d.Handle) SQ.call(d.Handle, "onCompanyDetailClose", this.detailMessage(d));
    };
    p.detailMessage = function (d) { return {Epoch: d.Epoch, OpenToken: d.Token, Request: d.Request, ReportID: d.Report, UID: d.UID, Serial: d.Serial}; };
    p.discardCompanyDetail = function (restoreFocus) {
        var d = this.mDetail || this.mPendingDetail, current = this.mDetail && this.detailCurrent();
        if (!d) return;
        this.mDetail = null; this.mPendingDetail = null;
        if (d.Layer) { clearTips(d.Layer); destroyScroll(d.Layer); d.Layer.remove(); }
        if (this.mDialog) this.mDialog.removeAttr("aria-hidden");
        if (restoreFocus && current) focusQuiet(d.Origin);
    };
    p.onCompanyDetailClosed = function (data) {
        var d = this.mDetail || this.mPendingDetail;
        if (!d || !data || data.Epoch !== d.Epoch || data.OpenToken !== d.Token || data.Request !== d.Request || data.ReportID !== d.Report || data.UID !== d.UID || data.Serial !== d.Serial) return;
        this.discardCompanyDetail(true);
    };
    p.openCompanyDetail = function (context, origin) {
        var sameReport = this.mVisible && this.mTab === "companies" && this.mData === context.Data && this.mData.Epoch === context.Epoch;
        sameReport = sameReport && this.mOpenToken === context.Token && this.mRequest === context.Request;
        sameReport = sameReport && this.mSQHandle === context.Handle && this.mCompanyReport === context.Report;
        if (!sameReport || !$.contains(this.mBody[0], origin[0])) return;
        this.closeCompanyDetail(false);
        if (this.mDetailSerial >= 2147483647) return;
        var self = this, pending = {Data: context.Data, Epoch: context.Epoch, Token: context.Token, Request: context.Request, Handle: context.Handle, Report: context.Report, Origin: origin, UID: context.Row.UID, Serial: ++this.mDetailSerial};
        this.mPendingDetail = pending;
        SQ.call(context.Handle, "onCompanyDetailOpen", this.detailMessage(pending), function (reply) {
            var accepted = reply && reply.Accepted === true && reply.Epoch === pending.Epoch && reply.OpenToken === pending.Token && reply.Request === pending.Request && reply.ReportID === pending.Report && reply.UID === pending.UID && reply.Serial === pending.Serial;
            var current = self.mPendingDetail === pending && self.mVisible && self.mTab === "companies" && self.mData === pending.Data && self.mData.Epoch === pending.Epoch && self.mOpenToken === pending.Token && self.mRequest === pending.Request && self.mSQHandle === pending.Handle && self.mCompanyReport === pending.Report && $.contains(self.mBody[0], origin[0]);
            if (!accepted || !current) {
                if (self.mPendingDetail === pending) self.mPendingDetail = null;
                if (accepted && self.mSQHandle === pending.Handle) SQ.call(pending.Handle, "onCompanyDetailClose", self.detailMessage(pending));
                return;
            }
            self.mPendingDetail = null; self.mountCompanyDetail(context, origin, pending.Serial);
        });
    };
    p.mountCompanyDetail = function (context, origin, serial) {
        var self = this, r = context.Row, profile = context.Profile;
        origin.trigger("hide-tooltip");
        var layer = $("<div class='dcp-company-popup-layer'/>").appendTo(this.mContainer);
        var popup = $("<div class='dcp-dialog dcp-company-popup' role='dialog' aria-modal='true' aria-label='Company details'/>").appendTo(layer);
        var heading = $("<div class='dcp-heading'/>").appendTo(popup);
        text(heading, "div", "Company profile", "dcp-title");
        var close = iconButton(heading, "Close", "cancel", function () { self.closeCompanyDetail(true); }, "dcp-company-popup-close");
        var bodyShell = $("<div class='dcp-body dcp-company-popup-body' role='document' tabindex='0' aria-label='Company profile'/>").appendTo(popup);
        var body = nativeScroll(bodyShell).Content;
        var detail = {Data: context.Data, Epoch: context.Epoch, Token: context.Token, Request: context.Request, Handle: context.Handle, Report: context.Report, Origin: origin, Layer: layer, Close: close, UID: r.UID, Serial: serial};
        this.mDetail = detail; this.mDialog.attr("aria-hidden", "true");
        var hero = $("<div class='dcp-company-heading'/>").appendTo(body);
        if (/^banner_[a-z0-9_]+$/.test(r.Banner)) image(hero, "ui/banners/" + r.Banner + ".png", "dcp-banner");
        var identity = $("<div class='dcp-company-identity'/>").appendTo(hero);
        text(identity, "h2", r.Name, "dcp-company-popup-name");
        if (typeof r.Focus === "string" && r.Focus.length) text(identity, "div", focusName(r.Focus), "dcp-muted");
        var status = ({active: "Active", destroyed: "Destroyed", disbanded: "Disbanded", unknown: "Missing"})[r.Status];
        tip(text(identity, "div", status + (context.Day === null ? "" : " · Report day " + context.Day), "dcp-company-popup-status dcp-muted"), status, [{Text: "Report day " + context.Day}, {Text: r.Kind === "player" ? "Company record" : "Dated report; not a live roster."}, {Text: r.Standing}]);
        var facts = $("<div class='dcp-company-facts'/>").appendTo(body), own = r.UID === 1 && r.Kind === "player";
        if (own) fact(facts, "asset_brothers", this.mData.Members.length, "Brothers", "Currently serving", "dcp-company-brothers");
        fact(facts, "ambition", r.Rank === null ? "—" : "#" + r.Rank, "Standing", "Regional report · day " + context.Day);
        fact(facts, "asset_business_reputation", r.Score === null ? "—" : r.Score, "Renown", own ? "Company renown" : "Reported estimate · day " + context.Day);
        if (profile) {
            var descriptors = $("<div class='dcp-profile-seals'/>").appendTo(facts);
            [["Background", "papers", profile.Background], ["Doctrine", "melee_skill", profile.Doctrine], ["Work", "contract_scroll", profile.Practice]].forEach(function (part) {
                var seal = $("<div class='dcp-profile-seal'/>").appendTo(descriptors); image(seal, "ui/icons/" + part[1] + ".png"); tip(seal, part[0], [{Text: part[2]}]);
            });
        }
        var captainNotes = renderCaptain(body, r, profile, context.Day), fateShown = captainNotes && captainNotes.Fate;
        var chronicle = $("<div class='dcp-company-known-chronicle'/>").appendTo(body), notes = [];
        if (r.Employer !== null) notes.push({Day: r.Employer.Day, Title: r.Employer.Name, Text: "Observed employer"});
        if (r.Region !== null) notes.push({Day: r.Region.Day, Title: r.Region.Name, Text: "Observed region"});
        if (!(captainNotes && captainNotes.News) && profile && typeof profile.News === "string" && number(profile.NewsDay) && number(context.Day) && profile.NewsDay <= context.Day && r.News !== null && profile.NewsDay === r.News.Day) {
            var workName = {watch: "Watch", escort: "Escort", patrol: "Patrol", beast: "Beast hunt", undead: "Undead hunt", siege: "Siege"}[r.News.Work] || "Company";
            notes.push({Day: profile.NewsDay, Title: r.News.Kind === 3 ? status : workName + " · " + (r.News.Kind === 1 ? "Completed" : "Setback"), Text: profile.News});
        }
        else if (!fateShown && (r.Status === "destroyed" || r.Status === "disbanded") && number(r.FateDay)) notes.push({Day: r.FateDay, Title: status, Text: r.PlayerCredit ? "Defeated by your company." : "Reported fate."});
        if (own && Array.isArray(this.mData.Recent)) this.mData.Recent.slice(0, 5).forEach(function (row) { if (number(row.Day) && typeof row.Title === "string") notes.push({Day: row.Day, Title: row.Title, Text: row.Text || ""}); });
        notes.sort(function (a, b) { return a.Day - b.Day; });
        notes.forEach(function (note) { recordLine(chronicle, note.Day, note.Title, note.Text, "dcp-company-known-entry"); });
        if (own) iconButton(body, "Chronicle", "papers", function () { if (!self.detailCurrent()) return; self.closeCompanyDetail(false); self.mTab = "chronicle"; self.render(); }, "dcp-company-own-chronicle");
        layer.on("keydown.dcp-company-detail", function (event) {
            if (!self.detailCurrent()) { self.closeCompanyDetail(false); return; }
            // Native world Escape owns the single child MenuStack pop. Sending
            // a second close request here could pop the parent in the same key.
            if (event.which === 27) { event.preventDefault(); event.stopImmediatePropagation(); self.mCompanyEscape = true; }
            else if (event.which === 9) {
                event.preventDefault(); event.stopImmediatePropagation();
                var stops = popup.find("[tabindex='0']"), index = stops.index(document.activeElement);
                stops.eq(event.shiftKey ? (index <= 0 ? stops.length - 1 : index - 1) : (index + 1) % stops.length).focus();
            }
        });
        updateScroll(layer); focusQuiet(close);
    };
    p.overview = function (parent) {
        var d = this.mData, c = d.Counters, body = parent || this.mBody, self = this;
        var heading = $("<div class='dcp-company-heading'/>").appendTo(body);
        if (typeof d.Banner === "string" && /^banner_[a-z0-9_]+$/.test(d.Banner)) image(heading, "ui/banners/" + d.Banner + ".png", "dcp-banner");
        var identity = $("<div class='dcp-company-identity'/>").appendTo(heading);
        text(identity, "div", d.Name, "dcp-company-name");
        tip(text(identity, "div", d.Origin, "dcp-subtitle"), d.Origin, [{Text: "Founded day " + d.Founded + " · " + d.Days + " days in service"}]);
        var stats = $("<div class='dcp-stats'/>").appendTo(body);
        fact(stats, "asset_brothers", d.Members.length, "Brothers", "Currently serving · " + c.fallen + " fallen");
        fact(stats, "ambition", c.victories, "Victories", c.victories + " won · " + c.defeats + " lost · " + c.withdrawals + " withdrawn");
        fact(stats, "contract_scroll", c.completed, "Contracts", c.completed + " completed · " + c.failed + " failed · " + c.cancelled + " cancelled");
        var standing = d.Benefits && d.Benefits.Rank !== null ? " · #" + d.Benefits.Rank : "";
        fact(stats, "asset_business_reputation", d.Renown, "Renown", "Regional standing" + standing + " · " + d.Reputation);
        var sheet = $("<div class='dcp-company-sheet'/>").appendTo(body), seals = $("<div class='dcp-company-seals'/>").appendTo(sheet);
        this.character(seals); this.honours(seals);
        var recent = $("<div class='dcp-recent-record'/>").appendTo(sheet);
        text(recent, "h2", "Chronicle");
        if (!d.Recent.length) text(recent, "p", "No entries yet", "dcp-empty");
        d.Recent.slice(0, 4).forEach(function (row) {
            function openRecord() {
                // Recent and the unfiltered first page share the same Chronicle ordering.
                self.mTab = "chronicle"; self.mKind = "all"; self.mPage = 0;
                self.render(null, null, row.ID);
            }
            recordLine(recent, row.Day, recordTitle(row), row.Text || "", "dcp-recent").addClass("dcp-open-chronicle")
                .attr({role: "button", tabindex: "0", "data-record-id": row.ID, "aria-label": "Read chronicle: " + recordTitle(row)})
                .on("click.dcp", openRecord).on("keydown.dcp", function (event) {
                    if (event.which === 13 || event.which === 32) { event.preventDefault(); openRecord(); }
                });
        });
    };
    p.honours = function (parent) {
        var body = parent || this.mBody, self = this, section = $("<div class='dcp-honours-section'/>").appendTo(body);
        var head = $("<div class='dcp-section-head'/>").appendTo(section); text(head, "h2", this.mProspects ? "Honours · Unearned shown" : "Honours");
        iconButton(head, this.mProspects ? "Hide unearned honours" : "Show unearned honours", "icon_locked", function () { self.mProspects = !self.mProspects; self.render(".dcp-prospects"); }, "dcp-prospects" + (this.mProspects ? " is-active" : ""));
        var grid = $("<div class='dcp-honour-grid'/>").appendTo(section), count = 0;
        this.mData.Honours.forEach(function (honour) {
            if (!honour.Earned && !self.mProspects) return;
            count++;
            var card = $("<div class='dcp-honour'/>").toggleClass("dcp-unearned", !honour.Earned).attr("data-honour-id", honour.ID).appendTo(grid);
            var art = $("<div class='dcp-medal'/>").appendTo(card);
            if (/^ui\/mods\/dynamic_company_profile\/honours\/(first_victory|ten_victories|five_streak|ten_contracts|thirty_days|twelve_members|top_three|unique_lead|rival_defeated)\.png$/.test(honour.Icon)) image(art, honour.Icon, "dcp-medal-art");
            else {
                if (safeIcon(honour.Icon)) image(art, honour.Icon === "ui/icons/icon_contract_swords.png" ? "ui/icons/melee_skill.png" : honour.Icon, "dcp-medal-centre");
                if (["Common", "Notable", "Renowned", "Legendary", "Mythical"].indexOf(honour.Tier) >= 0) image(art, "ui/mods/dynamic_company_profile/frames/" + honour.Tier.toLowerCase() + ".png", "dcp-medal-frame");
            }
            var lines = [{Text: honour.Description}, {Text: honour.Earned ? "Earned day " + honour.Day : Math.min(honour.Value, honour.Goal) + " of " + honour.Goal}];
            if (honour.PassiveBonus) lines.push({Icon: "ui/icons/special.png", Text: (honour.Earned ? "" : "When earned: ") + honour.PassiveBonus});
            if (honour.Inactive) lines.push({Icon: "ui/icons/locked_small.png", Text: "Provider absent"});
            tip(card, honour.Name, lines);
        });
        if (!count) text(grid, "span", "No honours yet", "dcp-empty");
    };
    p.character = function (parent) {
        var c = this.mData.Character, body = parent || this.mBody, self = this;
        if (!c || !Array.isArray(c.Rows)) return;
        var rows = c.Rows.filter(function (row) { return row && typeof row.ID === "string" && typeof row.Name === "string" && typeof row.Effect === "string" && (["temporary", "dormant", "permanent"].indexOf(row.Status) >= 0 || row.ID === "fear_immunity") && row.ID.indexOf("dcp_") !== 0; });
        if (this.mProspects) c.Rows.forEach(function (row) { if (row && typeof row.ID === "string" && typeof row.Name === "string" && typeof row.Effect === "string" && row.Status === "progress" && row.ID.indexOf("dcp_") !== 0) rows.push(row); });
        if (!rows.length) return;
        var section = $("<div class='dcp-character-group'/>").appendTo(body); text(section, "h2", "Company traits");
        var grid = $("<div class='dcp-character-grid'/>").appendTo(section);
        var icons = {quartermasters: "asset_food", paychest: "asset_money", blood_price: "obituary", expertise_orcs: "melee_skill", expertise_undead: "sturdiness", expertise_beasts: "damage_dealt", fear: "morale", fear_immunity: "bravery", fear_recovered: "bravery"};
        var fear = null;
        c.Rows.forEach(function (row) { if (row && row.ID === "fear" && row.Status === "temporary") fear = row; });
        rows.forEach(function (row) {
            var card = $("<div class='dcp-character-row'/>").attr({"data-character-id": row.ID, "data-character-status": row.Status}).toggleClass("dcp-unearned", row.Status === "progress").toggleClass("dcp-dormant", row.Status === "dormant").appendTo(grid);
            image(card, "ui/icons/" + (icons[row.ID] || "special") + ".png");
            if (row.Status === "dormant") image(card, "ui/icons/locked_small.png", "dcp-state-mark");
            if (row.Status === "temporary") image(card, "ui/icons/warning.png", "dcp-state-mark");
            var effect = row.Effect.replace("against this family, once per target", "against " + (row.ID === "expertise_orcs" ? "orcs" : row.ID === "expertise_undead" ? "undead" : "beasts"));
            var lines = [{Icon: "ui/icons/" + (icons[row.ID] || "special") + ".png", Text: row.Status === "dormant" ? "Dormant · " + effect : row.Status === "progress" ? (row.ID === "blood_price" ? "If acquired: " : "When earned: ") + effect : effect}];
            var causes = {quartermasters: "12 casualty-free victories; 30 company days.", paychest: "20 completed contracts.", blood_price: "20 combat deaths in the first 100 company days."};
            if (row.Status !== "progress") {
                lines.push({Text: row.Status === "permanent" || row.Status === "dormant" ? "Company-wide · Permanent" : "Company-wide"});
                if (causes[row.ID]) lines.push({Text: causes[row.ID]});
                else if (row.ID.indexOf("expertise_") === 0) lines.push({Text: "250 credited kills; 12 qualifying victories."});
            }
            if (number(row.Since)) lines.push({Text: "Since day " + row.Since});
            if (number(row.Until) && row.ID !== "fear") lines.push({Text: "Until day " + row.Until});
            if (row.Status === "progress" || row.Status === "temporary") {
                var unit = {quartermasters: " casualty-free victories", paychest: " completed contracts", blood_price: " combat deaths", fear: " qualifying victories"}[row.ID] || (row.ID.indexOf("expertise_") === 0 ? " credited kills" : "");
                var detail = row.Detail || "", progress = Math.min(row.Progress, row.Goal) + " of " + row.Goal + unit;
                if (row.ID === "fear" && number(row.Until)) {
                    progress += " · Ends day " + row.Until;
                    detail = detail.replace(/^Ends on day \d+ or after two qualifying victories(?:, whichever comes first)?\.\s*/, "");
                }
                lines.push({Text: progress});
                if (detail) lines.push({Text: detail});
            }
            else if (row.ID === "fear_immunity") lines.push({Text: "Cannot become shy before day " + row.Until});
            else if (row.Status === "dormant") {
                lines.push({Text: row.Detail ? row.Detail.replace(/^Earned\.\s*/, "").replace("Dormant while the company is shy of this enemy.", "Dormant while Family-shy.") : "Dormant while Family-shy."});
                if (fear && number(fear.Until) && number(fear.Goal) && number(fear.Progress) && fear.Goal > fear.Progress) {
                    var remaining = fear.Goal - fear.Progress;
                    lines.push({Text: "Resumes day " + fear.Until + " or after " + remaining + " qualifying " + (remaining === 1 ? "victory." : "victories.")});
                }
            }
            tip(card, row.Name, lines);
        });
    };
    function recordPager(parent, idle, page, setPage, render) {
        var nav = $("<div class='dcp-pagination'/>").hide().appendTo(parent);
        var previous = button(nav, "‹", function () {
            if (page() > 0) {
                var retain = previous[0] === document.activeElement;
                setPage(page() - 1);
                render(null, retain ? "previous" : null);
            }
        }, "dcp-page-previous").attr("aria-label", "Previous");
        var label = text(nav, "span", idle, "dcp-page-label");
        var next = button(nav, "›", function () {
            var retain = next[0] === document.activeElement;
            setPage(page() + 1);
            render(null, retain ? "next" : null);
        }, "dcp-page-next").attr("aria-label", "Next");
        previous.enableButton(false); next.enableButton(false);
        return {nav: nav, previous: previous, label: label, next: next};
    }
    function pageRows(rows, total, page) {
        return Array.isArray(rows) && rows.length === Math.min(25, Math.max(0, total - page * 25));
    }
    function livingNews(n, r, day) {
        if (n === null) return true;
        if (!n || r.Owner !== "dcp_living" || !number(n.Kind) || n.Kind < 1 || n.Kind > 3) return false;
        if (!number(n.Index) || !number(n.Day) || !number(day) || n.Day > day) return false;
        if (n.Kind === 3) return n.Index >= 1 && n.Index <= 12 && n.Work === "" && (r.Status === "destroyed" || r.Status === "disbanded") && n.Day === r.FateDay;
        return n.Index <= 2 && ["watch", "escort", "patrol", "beast", "undead", "siege"].indexOf(n.Work) >= 0;
    }
    function optionalNumber(value) { return value === null || number(value); }
    function optionalText(value) { return value === null || typeof value === "string"; }
    function companyRow(r, filter, day) {
        if (!r || !livingNews(r.News, r, day)) return false;
        if (!number(r.UID) || typeof r.Name !== "string" || typeof r.Banner !== "string" || r.Status !== filter) return false;
        if (!optionalNumber(r.Score) || !optionalNumber(r.Rank) || typeof r.Source !== "string") return false;
        if (r.Movement !== null && (typeof r.Movement !== "number" || Math.floor(r.Movement) !== r.Movement || Math.abs(r.Movement) > 23)) return false;
        if (!optionalText(r.Focus) || !optionalText(r.Standing)) return false;
        return [r.Employer, r.Region].every(function (v) { return v === null || (v && typeof v.Name === "string" && number(v.Day)); });
    }
    function chronicleRow(row) {
        return row && number(row.ID) && number(row.Day) && typeof row.Title === "string" && typeof row.Text === "string" && Array.isArray(row.Participants) && row.Participants.length <= 24 && row.Participants.every(function (person) { return person && number(person.UID) && person.UID > 0 && typeof person.Name === "string" && (person.DossierUID === null || (number(person.DossierUID) && person.DossierUID > 0)); });
    }
    p.companies = function (pageFocus) {
        this.mBody.addClass("dcp-has-pages dcp-companies-view");
        var self = this, filters = $("<div class='dcp-filters'/>").appendTo(this.mBody);
        recordFilters(filters, "Company records", [["active", "Standings"], ["destroyed", "Destroyed"], ["disbanded", "Disbanded"], ["unknown", "Missing"]], this.mCompanyFilter, function (value) {
            self.mCompanyFilter = value; self.mCompanyPage = 0; self.render(".dcp-record-filter[aria-pressed='true']");
        });
        var date = text(filters, "span", "", "dcp-report-date dcp-muted");
        var scroll = nativeScroll(this.mBody, "dcp-paged-scroll");
        var list = $("<div class='dcp-company-list' aria-live='polite'/>").appendTo(scroll.Content);
        viewState(list, "Loading report…", null, "dcp-pending");
        var pages = recordPager(this.mBody, "…", function () { return self.mCompanyPage; }, function (n) { self.mCompanyPage = n; }, function (focus, direction) { self.render(focus, direction); });
        var nav = pages.nav, previous = pages.previous, label = pages.label, next = pages.next;
        var request = ++this.mRequest, token = this.mOpenToken, epoch = this.mData.Epoch, page = this.mCompanyPage, filter = this.mCompanyFilter, handle = this.mSQHandle;
        SQ.call(handle, "onCompanies", {Epoch: epoch, OpenToken: token, Request: request, Page: page, Filter: filter}, function (result) {
            if (!self.mVisible || self.mRequest !== request || self.mOpenToken !== token || self.mSQHandle !== handle || self.mTab !== "companies") return;
            list.find('.dcp-pending').remove();
            var c = result && result.Companies;
            var valid = result && result.Epoch === epoch && result.OpenToken === token && result.Request === request && c && c.Filter === filter && c.Page === page && c.PageSize === 25 && number(c.Total) && number(c.ReportID) && c.ReportID >= self.mCompanyReport && pageRows(c.Rows, c.Total, page);
            if (valid) valid = (c.Day === null || number(c.Day)) && (c.NextReport === null || number(c.NextReport)) && c.Rows.every(function (r) { return companyRow(r, filter, c.Day); });
            if (!valid) { date.text(""); viewState(list, "Report unavailable", "Close and reopen this view."); updateScroll(self.mBody); restorePageFocus(self, pageFocus, previous, next); return; }
            self.mCompanyReport = c.ReportID;
            date.text(c.Day === null ? "No report yet" : "Report day " + c.Day);
            tip(date, "Regional report", [{Text: c.Basis}, {Text: c.Early ? "Witnessed battle update" : "Dated regional account"}, {Text: c.NextReport === null ? "" : "Next report day " + c.NextReport}]);
            if (!c.Rows.length) viewState(list, "No records yet");
            var profiles = {};
            if (Array.isArray(result.Charters)) result.Charters.forEach(function (profile) {
                if (profile && number(profile.UID) && typeof profile.Background === "string" && typeof profile.Doctrine === "string" && typeof profile.Practice === "string") profiles[profile.UID] = profile;
            });
            c.Rows.forEach(function (r) {
                var item = $("<div class='dcp-company-item'/>").appendTo(list);
                var row = $("<div class='dcp-rival-row'/>").toggleClass("dcp-player-row", r.UID === 1).appendTo(item);
                var standing = text(row, "div", filter === "active" && r.Rank !== null ? "#" + r.Rank : "—", "dcp-standing");
                if (filter === "active") text(standing, "div", r.Rank === null || r.Movement === null || r.Movement === 0 ? "" : (r.Movement > 0 ? "+" : "−") + Math.abs(r.Movement), "dcp-movement");
                var art = $("<div class='dcp-rival-art'/>").appendTo(row), placeholder = text(art, "span", "?", "dcp-banner-placeholder");
                if (/^banner_[a-z0-9_]+$/.test(r.Banner)) $("<img class='dcp-rival-banner' alt='Company banner'/>").on("error.dcp", function () { $(this).remove(); placeholder.show(); }).on("load.dcp", function () { placeholder.hide(); }).attr("src", Path.GFX + "ui/banners/" + r.Banner + ".png").appendTo(art);
                var copy = $("<div class='dcp-rival-copy'/>").appendTo(row);
                text(copy, "div", r.Name, "dcp-rival-name");
                if (typeof r.Focus === "string" && r.Focus.length) text(copy, "div", focusName(r.Focus), "dcp-muted dcp-company-focus");
                var score = $("<div class='dcp-rival-score'/>").appendTo(row);
                image(score, "ui/icons/asset_business_reputation.png"); text(score, "span", r.Score === null ? "—" : r.Score, "dcp-value");
                var hints = [{Text: r.Kind === "player" ? "Company renown" : "Reported estimate · day " + c.Day}, {Text: r.Standing}];
                if (r.Employer !== null) hints.push({Text: "Employer: " + r.Employer.Name + " · day " + r.Employer.Day});
                if (r.Region !== null) hints.push({Text: "Seen: " + r.Region.Name + " · day " + r.Region.Day});
                if (r.Gap) hints.push({Text: "Unrecorded interval before this sighting."});
                if (filter !== "active") hints.push({Text: (filter === "destroyed" ? "Destruction confirmed" : filter === "disbanded" ? "Disbanded" : "Fate unknown") + " · day " + r.FateDay + (r.PlayerCredit ? " · Defeated by your company" : "")});
                tip(row, r.Name, hints);
                var profile = (r.Owner === "dcp_rivals" || r.Owner === "dcp_ventures" || r.Owner === "dcp_living") && r.Kind === "addon" ? profiles[r.UID] : null;
                row.addClass("dcp-company-open").attr({role: "button", tabindex: "0", "data-company-uid": r.UID, "aria-haspopup": "dialog", "aria-label": "Read company profile: " + r.Name});
                if (profile) row.attr("data-company-profile", "true");
                if (profile && ["pale_sashes", "iron_measure", "cinder_hounds", "red_account"].indexOf(profile.Charter) >= 0) row.attr("data-company-charter", profile.Charter);
                var context = {Data: self.mData, Epoch: epoch, Token: token, Request: request, Handle: handle, Report: c.ReportID, Day: c.Day, Row: r, Profile: profile};
                row.on("click.dcp", function () { self.openCompanyDetail(context, row); }).on("keydown.dcp", function (event) { if (event.which === 13 || event.which === 32) { event.preventDefault(); self.openCompanyDetail(context, row); } });

            });
            label.text((page + 1) + " / " + Math.max(1, Math.ceil(c.Total / 25)));
            nav.toggle(c.Total > 25);
            previous.enableButton(page > 0); next.enableButton((page + 1) * 25 < c.Total);
            updateScroll(self.mBody);
            restorePageFocus(self, pageFocus, previous, next);
        });
    };
    p.chronicle = function (pageFocus, recordID) {
        this.mBody.addClass("dcp-has-pages");
        var self = this, filters = $("<div class='dcp-filters dcp-chronicle-filters'/>").appendTo(this.mBody);
        recordFilters(filters, "Chronicle records", [["all", "All"], ["battles", "Battles"], ["contracts", "Contracts"], ["people", "People"], ["stories", "Stories"]], this.mKind, function (value) {
            self.mKind = value; self.mPage = 0; self.render(".dcp-record-filter[aria-pressed='true']");
        });
        var scroll = nativeScroll(this.mBody, "dcp-paged-scroll dcp-chronicle-scroll");
        var list = $("<div class='dcp-entries' aria-live='polite'/>").appendTo(scroll.Content);
        viewState(list, "Loading…", null, "dcp-pending");
        var pages = recordPager(this.mBody, "Loading…", function () { return self.mPage; }, function (n) { self.mPage = n; }, function (focus, direction) { self.render(focus, direction); });
        var nav = pages.nav, previous = pages.previous, label = pages.label, next = pages.next;
        var request = ++this.mRequest, token = this.mOpenToken, epoch = this.mData.Epoch, page = this.mPage, kind = this.mKind, handle = this.mSQHandle;
        SQ.call(handle, "onQuery", {Epoch: epoch, OpenToken: token, Request: request, Page: page, Kind: kind}, function (result) {
            if (!self.mVisible || self.mRequest !== request || self.mOpenToken !== token || self.mSQHandle !== handle || self.mTab !== "chronicle") return;
            list.find('.dcp-pending').remove();
            var c = result && result.Chronicle;
            function unavailable(detail) {
                viewState(list, "Record unavailable", detail); label.text("Unavailable"); updateScroll(self.mBody);
                restorePageFocus(self, recordID ? "record" : pageFocus, previous, next);
            }
            if (!result || result.Epoch !== epoch || result.OpenToken !== token || result.Request !== request || result.Kind !== kind || !c || c.Page !== page || c.PageSize !== 25 || !number(c.Total) || !pageRows(c.Rows, c.Total, page)) {
                unavailable("Close and reopen this view."); return;
            }
            var valid = c.Rows.every(chronicleRow);
            if (!valid) { unavailable("Close and reopen this view."); return; }
            if (recordID && !c.Rows.some(function (row) { return row.ID === recordID; })) { unavailable("This entry is no longer on the recent page."); return; }
            if (!c.Rows.length) viewState(list, "No records yet");
            var selected = null;
            c.Rows.forEach(function (row) {
                var entry = $("<div class='dcp-entry'/>").appendTo(list);
                var head = $("<div class='dcp-entry-head' role='button' tabindex='0' aria-expanded='false'/>").appendTo(entry);
                head.attr("data-record-id", row.ID);
                image(head, "ui/icons/" + ({battles: "melee_skill", contracts: "contract_scroll", people: "asset_brothers", stories: "papers"}[row.Kind] || "papers") + ".png", "dcp-entry-icon");
                text(head, "span", "Day " + row.Day, "dcp-entry-day");
                var copy = $("<div class='dcp-entry-copy'/>").appendTo(head);
                text(copy, "div", recordTitle(row), "dcp-entry-title");
                var summary = account(row.Text), hasAccount = $.trim(summary).length > 0 && summary !== row.Title;
                var shown = hasAccount && summary.length <= 240;
                if (shown) text(copy, "div", summary, "dcp-entry-summary");
                var expandable = (hasAccount && !shown) || row.Participants.length > 0;
                tip(head, row.Title, [{Text: "Day " + row.Day}, {Text: expandable ? "Enter or Space expands this record. Page Up/Down, Home or End reads the account." : "Company chronicle record."}]);
                var indicator = expandable ? text(head, "span", "+", "dcp-entry-toggle").attr("aria-hidden", "true") : null;
                if (!expandable) head.removeAttr("role aria-expanded").addClass("dcp-entry-static");
                var detail = $("<div class='dcp-entry-detail'/>").hide().appendTo(entry);
                if (hasAccount && !shown) text(detail, "p", summary, "dcp-story-text");
                if (row.Participants.length) text(detail, "p", row.Participants.map(function (person) { return person.Name; }).join(", "), "dcp-participants");
                function toggle() { var open = head.attr("aria-expanded") !== "true"; head.attr("aria-expanded", String(open)); indicator.text(open ? "−" : "+"); detail.toggle(open); updateScroll(self.mBody); }
                if (expandable) head.on("click.dcp", toggle).on("keydown.dcp", function (event) { if (event.which === 13 || event.which === 32) { event.preventDefault(); toggle(); } });
                if (row.ID === recordID) {
                    selected = head;
                    if (expandable) { head.attr("aria-expanded", "true"); indicator.text("−"); detail.show(); }
                }
            });
            label.text((page + 1) + " / " + Math.max(1, Math.ceil(c.Total / 25)));
            nav.toggle(c.Total > 25);
            previous.enableButton(page > 0); next.enableButton((page + 1) * 25 < c.Total);
            updateScroll(self.mBody);
            if (selected && document.activeElement === self.mBody[0]) {
                // Reveal the row through the native scroll widget, preserving quiet focus.
                focusQuiet(selected);
                var viewport = scroll.List.aciScrollBar("container");
                var offset = selected[0].getBoundingClientRect().top - viewport[0].getBoundingClientRect().top;
                scroll.List.trigger("scroll", {top: Math.max(0, viewport.scrollTop() + offset)});
            }
            restorePageFocus(self, pageFocus, previous, next);
        });
    };
    registerScreen("CompanyProfileScreen", new CompanyProfileScreen());
    var originalCreate = WorldScreenTopbarOptionsModule.prototype.createDIV;
    WorldScreenTopbarOptionsModule.prototype.createDIV = function (parent) {
        originalCreate.call(this, parent);
        var self = this;
        this.mContainer.closest(".right-module-container").addClass("dcp-has-company");
        this.mDCPButton = this.mQuitButton.parent().createImageButton(Path.GFX + "ui/icons/contract_scroll.png", function () {
            if (self.mSQHandle !== null) SQ.call(self.mSQHandle, "DCP_onCompanyPressed");
        }, "l-image-button dcp-topbar-button", 6).attr("aria-label", "Company Profile");
        this.mDCPButton.insertBefore(this.mQuitButton);
    };
    var originalBindTooltips = WorldScreenTopbarOptionsModule.prototype.bindTooltips;
    WorldScreenTopbarOptionsModule.prototype.bindTooltips = function () {
        originalBindTooltips.call(this);
        this.mDCPButton.bindTooltip({contentType: "verbatim", tooltip: [
            {id: 1, type: "title", text: "Company Profile"},
            {id: 2, type: "description", text: "Company, chronicle and regional standings."}
        ]});
    };
    var originalUnbindTooltips = WorldScreenTopbarOptionsModule.prototype.unbindTooltips;
    WorldScreenTopbarOptionsModule.prototype.unbindTooltips = function () {
        if (this.mDCPButton) this.mDCPButton.trigger("hide-tooltip").unbindTooltip();
        originalUnbindTooltips.call(this);
    };
    var originalDestroy = WorldScreenTopbarOptionsModule.prototype.destroyDIV;
    WorldScreenTopbarOptionsModule.prototype.destroyDIV = function () {
        this.mContainer.closest(".right-module-container").removeClass("dcp-has-company");
        if (this.mDCPButton) { this.mDCPButton.trigger("hide-tooltip").unbindTooltip(); this.mDCPButton.remove(); this.mDCPButton = null; }
        originalDestroy.call(this);
    };
}());
