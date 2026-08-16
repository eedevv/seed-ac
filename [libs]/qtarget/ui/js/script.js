/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

let targetData = null;

const updateLabel = state => {
    if (state) {
    } else {
        $('.target-label').html('');
        $('.target-interaction').html('');
    }
}

const updateMousePosition = (x, y) => {
    if (x === undefined || y === undefined) {
        return;
    }

    const wrapper = $('.target-wrapper');
    wrapper.css({
        'position': 'fixed',
        'left': `${x}px`,
        'top': `${y}px`
    });
}

const showUi = state => {
    if (state) {
        updateLabel(false);
        $('.target-wrapper').show();
    } else {
        $('.target-wrapper').hide();
    }
}

const toggleSubMenu = parentIndex => {
    $(`.target-item`).each(function () {
        const index = $(this).attr('id').split('-')[1];

        if (index !== parentIndex) {
            const submenu = $(`.submenu-of-${index}`);
            const arrow = $(`#arrow-${index}`);

            if (submenu.is(':visible')) {
                submenu.hide();
                arrow.removeClass('fa-chevron-down').addClass('fa-chevron-right');
            }
        }
    });

    const submenu = $(`.submenu-of-${parentIndex}`);
    const arrow = $(`#arrow-${parentIndex}`);

    if (submenu.is(':visible')) {
        arrow.removeClass('fa-chevron-right').addClass('fa-chevron-down');
    } else {
        arrow.removeClass('fa-chevron-down').addClass('fa-chevron-right');
    }
}

window.addEventListener('message', function (event) {
    const item = event.data;

    if (item.response === 'openTarget') {
        showUi(true);
    } else if (item.response === 'closeTarget') {
        showUi(false);
        $('.target-label').html('');
    } else if (item.response === 'validTarget') {
        targetData = item.data;
        $('.target-interaction').html(targetData.length === 1 ? targetData[0].label : 'Intéragir');
        updateLabel(true);
    } else if (item.response === 'cursorPosition') {
        updateMousePosition(item.x, item.y);
    } else if (item.response === 'clickTarget') {
        if (targetData.length === 1) {
            window.postMessage({action: "selectTarget", id: 1})
            showUi(false);
        } else {
            $('.target-label').html('');

            let lastMainIndex = null;
            let lastSubIndex = {};

            for (let [index, itemData] of Object.entries(targetData)) {
                if (itemData !== null) {

                    index = Number(index) + 1;

                    const marginLeft = itemData.level * 20

                    const nextItem = targetData[index];
                    const hasSubmenu = nextItem && nextItem.level > itemData.level;

                    const arrowIcon = hasSubmenu ? `<i class='fas fa-chevron-right fa-pull-right' id='arrow-${index}'></i>` : '';


                    $('.target-label').append(
                        `<div class='target-item' id='item-${index}' style='margin-left: ${marginLeft}px' ><i class='${itemData.icon} fa-fw fa-pull-left target-icon'></i>${itemData.label}${arrowIcon}</div>`
                    );

                    if (itemData.level === 0) {
                        lastMainIndex = index;
                        lastSubIndex = {};
                    } else {
                        const parentIndex = itemData.level === 1 ? lastMainIndex : lastSubIndex[itemData.level - 1];
                        if (parentIndex !== undefined) {
                            const item = $(`#item-${index}`);
                            item.hide();
                            item.addClass(`submenu-of-${parentIndex}`);
                        }
                        lastSubIndex[itemData.level] = index;
                    }

                    $(`#item-${index}`).css('padding-top', '0.75vh');
                }
            }

            $('.target-interaction').html('');
            updateLabel(true);
            updateMousePosition(item.mousePosition.x, item.mousePosition.y)
        }
    } else if (item.response === 'leftTarget') {
        updateLabel(false);
    }
});

const doc = $(document);

doc.on('mousedown', (event) => {
    switch (event.which) {
        case 1: {
            const target = $(event.target).closest('.target-item');
            const id = target.attr('id');

            if (id) {
                const numericId = id.split('-')[1];
                const submenu = $(`.submenu-of-${numericId}`);
                const hasSubmenu = submenu.length > 0;

                if (hasSubmenu) {
                    submenu.toggle();
                    toggleSubMenu(numericId);
                } else {
                    window.postMessage({action: "selectTarget", id: numericId})
                    $('.target-label').html('');

                    showUi(false);
                }
            } else {
                window.postMessage({action: "leftTarget"})
                showUi(false);
            }
            break;
        }
        case 3: {
            window.postMessage({action: "leftTarget"})
            showUi(false);
            break;
        }
    }
});

doc.on('keydown', (event) => {
    switch (event.key) {
        case 'Escape':
        case 'Backspace': {
            window.postMessage({action: "leftTarget"})
            showUi(false);
        }
    }
});

doc.on('mouseover', (event) => {
    const id = event.target.id;

    if (id) $(`#${id}`).css('color', 'var(--primary)');
});

doc.on('mouseout', (event) => {
    const id = event.target.id;

    if (id) $(`#${id}`).css('color', 'white');
});