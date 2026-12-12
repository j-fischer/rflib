/*
 * Copyright (c) 2026 Johannes Fischer <fischer.jh@gmail.com>
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice,
 *    this list of conditions and the following disclaimer.
 * 2. Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in the
 *    documentation and/or other materials provided with the distribution.
 * 3. Neither the name "RFLIB", the name of the copyright holder, nor the names of its
 *    contributors may be used to endorse or promote products derived from
 *    this software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
 * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
 * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 * CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
 * ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
 * POSSIBILITY OF SUCH DAMAGE.
 */
import { createElement } from 'lwc';
import RflibAccessLogContainer from 'c/rflibAccessLogContainer';
import logView from '@salesforce/apex/rflib_AccessLogController.logView';

jest.mock('c/rflibLogger', () => {
    return {
        createLogger: jest.fn(() => ({
            debug: jest.fn(),
            info: jest.fn(),
            warn: jest.fn(),
            error: jest.fn()
        }))
    };
});

jest.mock('@salesforce/apex/rflib_AccessLogController.logView', () => ({ default: jest.fn() }), { virtual: true });

const RECORD_ID = '500000000000001AAA';
const OTHER_RECORD_ID = '500000000000002AAA';

const flushPromises = () => new Promise((resolve) => setTimeout(resolve, 0));

const createComponent = (props) => {
    const element = createElement('c-rflib-access-log-container', { is: RflibAccessLogContainer });
    Object.assign(element, props);
    document.body.appendChild(element);
    return element;
};

describe('c-rflib-access-log-container', () => {
    beforeEach(() => {
        logView.mockResolvedValue(undefined);
    });

    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('logs the view once when the component is connected', async () => {
        createComponent({ configName: 'Case_Record_Page', recordId: RECORD_ID });
        await flushPromises();

        expect(logView).toHaveBeenCalledTimes(1);
        expect(logView).toHaveBeenCalledWith({ configName: 'Case_Record_Page', recordId: RECORD_ID });
    });

    it('does not log the same record twice', async () => {
        const element = createComponent({ configName: 'Case_Record_Page', recordId: RECORD_ID });
        element.recordId = RECORD_ID;
        await flushPromises();

        expect(logView).toHaveBeenCalledTimes(1);
    });

    it('logs again when a console tab reuses the component for another record', async () => {
        const element = createComponent({ configName: 'Case_Record_Page', recordId: RECORD_ID });
        element.recordId = OTHER_RECORD_ID;
        await flushPromises();

        expect(logView).toHaveBeenCalledTimes(2);
        expect(logView).toHaveBeenLastCalledWith({ configName: 'Case_Record_Page', recordId: OTHER_RECORD_ID });
    });

    it('does not log without a config name or record ID', async () => {
        createComponent({ recordId: RECORD_ID });
        createComponent({ configName: 'Case_Record_Page' });
        await flushPromises();

        expect(logView).not.toHaveBeenCalled();
    });

    it('renders nothing and keeps the page working when logging fails', async () => {
        logView.mockRejectedValue({ body: { message: 'failure' } });

        const element = createComponent({ configName: 'Case_Record_Page', recordId: RECORD_ID });
        await flushPromises();

        expect(logView).toHaveBeenCalledTimes(1);
        expect(element.shadowRoot.childNodes.length).toBe(0);
    });
});
